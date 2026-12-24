// ignore_for_file: avoid_print, use_build_context_synchronously

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/api/providers/status_provider.dart';
import 'package:folio/database/token_vault.dart';
import 'package:folio/helpers/token_log.dart';
import 'package:folio/models/kreta_auth_app.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/models/user.dart';
import 'package:folio_kreta_api/client/api.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart' as http;
import 'dart:async';

/// File bytes of a download. An error page is not the file: saving it would
/// show up as a broken attachment that never recovers.
Uint8List? downloadedBytes(http.Response res) =>
    res.statusCode >= 200 && res.statusCode < 300 ? res.bodyBytes : null;

enum AuthRetry { none, resend, refresh }

/// What to do after a 401. It usually means the access token expired while
/// the app was open, so the first attempt gets one retry: with the token a
/// parallel request already refreshed ([AuthRetry.resend]), or after a
/// refresh. Never for the IDP itself: the refresh goes through it and would
/// wait for itself.
AuthRetry unauthorizedRetry({
  required String url,
  required bool autoHeader,
  required int attempt,
  required String? sentAuth,
  required String? currentToken,
}) {
  if (attempt > 0 || !autoHeader || BaseKreta.isIdpUrl(url)) {
    return AuthRetry.none;
  }
  if (currentToken != null &&
      currentToken.isNotEmpty &&
      sentAuth != "Bearer $currentToken") {
    return AuthRetry.resend;
  }
  return AuthRetry.refresh;
}

/// Outcome of a token refresh response: 'success' only with a new access
/// token, 'refresh_token_expired' when KRÉTA rejected the refresh token (the
/// user has to log in again), null when unknown (offline, other error).
String? refreshResult(Map? res) {
  if (res == null) return null;
  if (res["error"] == "invalid_grant") return 'refresh_token_expired';
  if (res.containsKey("error")) return null;
  return res["access_token"] is String ? 'success' : null;
}

/// After KRÉTA rejected [sent]: the refresh token a background run (own
/// client, same secure storage) stored in the meantime, if any. KRÉTA rotates
/// refresh tokens, so the app's copy goes stale when the background refreshes
/// first; without this the user would have to log in again.
String? newerRefreshToken({required String sent, required String? stored}) {
  if (stored == null || stored.isEmpty || stored == sent) return null;
  return stored;
}

class KretaClient {
  /// The official app's API key, sent with every non-IDP request.
  static const _apiKey = "21ff6c25-d1da-4a68-a811-c881a6057463";

  /// Sent by default (temporary compatibility, see ugyved/). KRÉTA also
  /// served Tinta without it in a test on 2026-10-31:
  /// --dart-define=TINTA_NO_APIKEY=true
  static const _sendApiKey = !bool.fromEnvironment("TINTA_NO_APIKEY");

  String? accessToken;
  String? refreshToken;
  String? idToken;
  String? userAgent;

  /// Parents' requests present themselves as the official guardian app.
  String? get _roleUserAgent => userAgent == null
      ? null
      : KretaAuthApp.forRole(_user.user?.role ?? Role.student)
          .userAgent(userAgent!);
  String? idpApplicationCookie;
  late http.Client client;

  /// A hung request would keep the sync lock held forever (no more refreshes).
  static const requestTimeout = Duration(seconds: 30);

  late final SettingsProvider _settings;
  late final UserProvider _user;
  late final DatabaseProvider _database;
  DatabaseProvider get database => _database;
  late final StatusProvider _status;

  KretaClient({
    this.accessToken,
    required SettingsProvider settings,
    required UserProvider user,
    required DatabaseProvider database,
    required StatusProvider status,
  })  : _settings = settings,
        _user = user,
        _database = database,
        _status = status,
        userAgent = settings.config.userAgent {
    var ioclient = HttpClient();
    ioclient.badCertificateCallback = _checkCerts;
    client = http.IOClient(ioclient);
  }

  // Only called for certificates that FAILED validation. Accepting them would
  // let anyone on the same Wi-Fi read the KRÉTA traffic (tokens included), so
  // this is allowed only in debug builds.
  bool _checkCerts(X509Certificate cert, String host, int port) {
    return kDebugMode && _settings.developerMode;
  }

  /// [optional]: a call for a feature the school may not have (study kit,
  /// licence, DKT…). Its 400/403/empty answers mean "not here", not "KRÉTA
  /// is broken", so it doesn't touch the status bar.
  Future<dynamic> getAPI(
    String url, {
    Map<String, String>? headers,
    bool autoHeader = true,
    bool json = true,
    bool rawResponse = false,
    bool optional = false,
  }) async {
    Map<String, String> headerMap;

    if (rawResponse) json = false;

    if (headers != null) {
      headerMap = headers;
    } else {
      headerMap = {};
    }

    if (accessToken == null || accessToken == '') {
      accessToken = _user.user?.accessToken;
    }

    try {
      http.Response? res;

      for (int i = 0; i < 2; i++) {
        if (autoHeader) {
          if (!headerMap.containsKey("authorization") && accessToken != null) {
            headerMap["authorization"] = "Bearer $accessToken";
          }
          if (!headerMap.containsKey("user-agent") && _roleUserAgent != null) {
            headerMap["user-agent"] = _roleUserAgent!;
          }
          if (!headerMap.containsKey("cookie") &&
              idpApplicationCookie != null &&
              idpApplicationCookie!.isNotEmpty) {
            headerMap["cookie"] = "idp.application=$idpApplicationCookie";
          }
          if (_sendApiKey &&
              !headerMap.containsKey("apiKey") &&
              !BaseKreta.isIdpUrl(url)) {
            headerMap["apiKey"] = _apiKey;
          }
        }

        res = await client
            .get(Uri.parse(url), headers: headerMap)
            .timeout(requestTimeout);
        if (!optional) _status.triggerRequest(res);

        if (res.statusCode != 401 ||
            !await _retryAfter401(url, autoHeader, i, headerMap)) {
          break;
        }
      }

      if (res == null) throw "Login error";
      if (res.body == 'invalid_grant' || res.body.replaceAll(' ', '') == '') {
        throw "Auth error";
      }

      if (json) {
        return jsonDecode(res.body);
      } else if (rawResponse) {
        return downloadedBytes(res);
      } else {
        return res.body;
      }
    } on http.ClientException catch (error) {
      print(
          "ERROR: KretaClient.getAPI ($url) ClientException: ${error.message}");
    } catch (error) {
      print("ERROR: KretaClient.getAPI ($url) ${error.runtimeType}: $error");
    }
  }

  Future<dynamic> postAPI(
    String url, {
    Map<String, String>? headers,
    bool autoHeader = true,
    bool json = true,
    Object? body,
    // Return the raw http.Response (status + body) instead of the body.
    bool rawResponse = false,
    void Function(Future<http.Response> request)? onTimeout,
  }) async {
    Map<String, String> headerMap;

    if (headers != null) {
      headerMap = headers;
    } else {
      headerMap = {};
    }

    if (accessToken == null || accessToken == '') {
      accessToken = _user.user?.accessToken;
    }

    try {
      http.Response? res;

      for (int i = 0; i < 2; i++) {
        if (autoHeader) {
          if (!headerMap.containsKey("authorization") && accessToken != null) {
            headerMap["authorization"] = "Bearer $accessToken";
          }
          if (!headerMap.containsKey("user-agent") && _roleUserAgent != null) {
            headerMap["user-agent"] = _roleUserAgent!;
          }
          if (!headerMap.containsKey("cookie") &&
              idpApplicationCookie != null &&
              idpApplicationCookie!.isNotEmpty) {
            headerMap["cookie"] = "idp.application=$idpApplicationCookie";
          }
          if (!headerMap.containsKey("content-type")) {
            headerMap["content-type"] = "application/json";
          }
          if (_sendApiKey &&
              !headerMap.containsKey("apiKey") &&
              !BaseKreta.isIdpUrl(url)) {
            headerMap["apiKey"] = _apiKey;
          }
          if (url.contains('kommunikacio/uzenetek')) {
            headerMap["X-Uzenet-Lokalizacio"] = "hu-HU";
          }
        }

        final request =
            client.post(Uri.parse(url), headers: headerMap, body: body);
        res = await request.timeout(requestTimeout, onTimeout: () {
          onTimeout?.call(request);
          throw TimeoutException("no answer", requestTimeout);
        });
        if (res.statusCode != 401 ||
            !await _retryAfter401(url, autoHeader, i, headerMap)) {
          break;
        }
      }

      if (res == null) throw "Login error";

      if (rawResponse) return res;
      if (json) {
        return jsonDecode(res.body);
      } else {
        return res.body;
      }
    } on http.ClientException catch (error) {
      _lastPostError = "ClientException";
      print(
          "ERROR: KretaClient.postAPI ($url) ClientException: ${error.message}");
    } catch (error) {
      _lastPostError = "${error.runtimeType}";
      print("ERROR: KretaClient.postAPI ($url) ${error.runtimeType}: $error");
    }
  }

  /// Uploads one file to KRÉTA's temporary storage the way the official app
  /// does (multipart part "fajl", URL-encoded filename). null = no response.
  Future<http.Response?> uploadFile(
    String url, {
    required List<int> bytes,
    required String fileName,
  }) async {
    final token = accessToken?.isNotEmpty == true
        ? accessToken
        : _user.user?.accessToken;
    try {
      final request = http.MultipartRequest("POST", Uri.parse(url));
      if (token != null) request.headers["authorization"] = "Bearer $token";
      if (_roleUserAgent != null) request.headers["user-agent"] = _roleUserAgent!;
      if (_sendApiKey) request.headers["apiKey"] = _apiKey;
      request.files.add(http.MultipartFile.fromBytes("fajl", bytes,
          filename: Uri.encodeComponent(fileName)));
      // Sending the body is part of send(): give slow mobile uplinks time.
      const uploadTimeout = Duration(minutes: 3);
      final streamed = await client.send(request).timeout(uploadTimeout);
      return await http.Response.fromStream(streamed).timeout(requestTimeout);
    } catch (error) {
      print("ERROR: KretaClient.uploadFile ($url) ${error.runtimeType}");
      return null;
    }
  }

  Future<dynamic> deleteAPI(
    String url, {
    Map<String, String>? headers,
    bool autoHeader = true,
  }) async {
    Map<String, String> headerMap = headers ?? {};

    if (accessToken == null || accessToken == '') {
      accessToken = _user.user?.accessToken;
    }

    try {
      http.Response? res;

      for (int i = 0; i < 2; i++) {
        if (autoHeader) {
          if (!headerMap.containsKey("authorization") && accessToken != null) {
            headerMap["authorization"] = "Bearer $accessToken";
          }
          if (!headerMap.containsKey("user-agent") && _roleUserAgent != null) {
            headerMap["user-agent"] = _roleUserAgent!;
          }
          if (_sendApiKey &&
              !headerMap.containsKey("apiKey") &&
              !BaseKreta.isIdpUrl(url)) {
            headerMap["apiKey"] = _apiKey;
          }
        }

        res = await client
            .delete(Uri.parse(url), headers: headerMap)
            .timeout(requestTimeout);
        _status.triggerRequest(res);

        if (res.statusCode == 401) {
          headerMap.remove("authorization");
        } else {
          break;
        }

        await Future.delayed(const Duration(milliseconds: 1500));
      }

      if (res == null) throw "Login error";
      return res.statusCode;
    } on http.ClientException catch (error) {
      print(
          "ERROR: KretaClient.deleteAPI ($url) ClientException: ${error.message}");
    } catch (error) {
      print(
          "ERROR: KretaClient.deleteAPI ($url) ${error.runtimeType}: $error");
    }
  }

  Future<dynamic> postFormAPI(
    String url, {
    Map<String, String>? headers,
    bool autoHeader = true,
    Map<String, String>? formFields,
    // true: returns the whole http.Response (status + body) instead of the
    // status code, so callers can read KRÉTA's error message.
    bool fullResponse = false,
  }) async {
    Map<String, String> headerMap = headers ?? {};

    if (accessToken == null || accessToken == '') {
      accessToken = _user.user?.accessToken;
    }

    try {
      http.Response? res;

      for (int i = 0; i < 2; i++) {
        if (autoHeader) {
          if (!headerMap.containsKey("authorization") && accessToken != null) {
            headerMap["authorization"] = "Bearer $accessToken";
          }
          if (!headerMap.containsKey("user-agent") && _roleUserAgent != null) {
            headerMap["user-agent"] = _roleUserAgent!;
          }
          headerMap["content-type"] =
              "application/x-www-form-urlencoded; charset=UTF-8";
          if (_sendApiKey &&
              !headerMap.containsKey("apiKey") &&
              !BaseKreta.isIdpUrl(url)) {
            headerMap["apiKey"] = _apiKey;
          }
        }

        final encoded = (formFields ?? {})
            .entries
            .map((e) =>
                "${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}")
            .join("&");

        res = await client
            .post(Uri.parse(url), headers: headerMap, body: encoded)
            .timeout(requestTimeout);
        _status.triggerRequest(res);

        if (res.statusCode == 401) {
          headerMap.remove("authorization");
        } else {
          break;
        }

        await Future.delayed(const Duration(milliseconds: 1500));
      }

      if (res == null) throw "Login error";
      return fullResponse ? res : res.statusCode;
    } on http.ClientException catch (error) {
      print(
          "ERROR: KretaClient.postFormAPI ($url) ClientException: ${error.message}");
    } catch (error) {
      print(
          "ERROR: KretaClient.postFormAPI ($url) ${error.runtimeType}: $error");
    }
  }

  // In-flight token refresh, per user. Account switching and screens can call
  // refreshLogin() several times at once; KRÉTA rotates the refresh token, so
  // parallel calls with the same token could be rejected (invalid_grant).
  // Static: the background check of the other accounts uses its own clients.
  static final Map<String, Future<String?>> _refreshing = {};

  /// Refresh requests that ran into [requestTimeout], per user. KRÉTA may have
  /// replaced the token already, and then only their answer holds the valid
  /// one. Typical on a phone that froze the app during a background run.
  static final Map<String, Future<bool>> _late = {};

  /// How long the next refresh waits for such an answer before it sends the
  /// old token again.
  static const _lateGrace = Duration(seconds: 5);

  /// Drops the rejected token from [headerMap] (the next attempt adds the
  /// current one) and refreshes if needed. false = don't retry.
  Future<bool> _retryAfter401(String url, bool autoHeader, int attempt,
      Map<String, String> headerMap) async {
    final retry = unauthorizedRetry(
      url: url,
      autoHeader: autoHeader,
      attempt: attempt,
      sentAuth: headerMap.remove("authorization"),
      currentToken: accessToken,
    );
    if (retry == AuthRetry.none) return false;
    if (retry == AuthRetry.resend) return true;
    print("DEBUG: 401, refreshing login");
    return await refreshLogin(force: true) == 'success';
  }

  /// [force]: refresh even if the token isn't expired by the phone's clock
  /// (KRÉTA rejected it, or the clock is off).
  Future<String?> refreshLogin({bool force = false}) {
    final userId = _user.user?.id;
    if (userId == null) return Future.value(null);
    final running = _refreshing[userId];
    if (running != null) return running;
    final future = _refreshLogin(force: force).whenComplete(() {
      _refreshing.remove(userId);
    });
    _refreshing[userId] = future;
    return future;
  }

  /// One refresh request to the IDP, logged in [TokenLog] (fingerprints
  /// only). null = no usable answer.
  Future<Map?> _postRefresh(
      User user, String token, Map<String, String> headers, String why) async {
    final watch = Stopwatch()..start();
    final sentAt = DateTime.now();
    _lastPostError = null;
    final raw = await postAPI(KretaAPI.login,
        headers: headers,
        rawResponse: true,
        onTimeout: (request) => _awaitLate(user, token, sentAt, request),
        body: User.refreshBody(
          refreshToken: token,
          instituteCode: user.instituteCode,
        ));
    Map? res;
    String status;
    if (raw is http.Response) {
      status = "${raw.statusCode}";
      try {
        final decoded = jsonDecode(raw.body);
        if (decoded is Map) res = decoded;
      } catch (_) {}
    } else {
      status = "nincs-valasz(${_lastPostError ?? '?'})";
    }
    TokenLog.add("frissites", {
      "miert": why,
      "kuldott": TokenLog.fingerprint(token),
      "http": status,
      "hiba": res?["error"] ?? "-",
      "uj": TokenLog.fingerprint(res?["refresh_token"]?.toString()),
      "lejar": res?["expires_in"] ?? "-",
      "ms": watch.elapsedMilliseconds,
    });
    return res;
  }

  void _awaitLate(
      User user, String sent, DateTime sentAt, Future<http.Response> request) {
    late final Future<bool> pending;
    pending = _saveLate(user, sent, sentAt, request).whenComplete(() {
      if (identical(_late[user.id], pending)) _late.remove(user.id);
    });
    _late[user.id] = pending;
  }

  /// Saves the login from an answer that came after the time limit. true =
  /// the account has a fresh login.
  Future<bool> _saveLate(User user, String sent, DateTime sentAt,
      Future<http.Response> request) async {
    try {
      final raw = await request;
      final res = jsonDecode(raw.body);
      if (res is! Map || refreshResult(res) != 'success') return false;
      final token = res["refresh_token"]?.toString();
      // Signed out in the meantime: end this login at KRÉTA as well.
      if (!_user.getUsers().any((u) => u.id == user.id)) {
        if (token != null) await _revoke(token);
        return false;
      }
      // A later refresh succeeded, this answer is out of date.
      if (user.refreshToken != sent) return false;
      TokenLog.add("kesoi-valasz", {
        "kuldott": TokenLog.fingerprint(sent),
        "uj": TokenLog.fingerprint(token),
        "ms": DateTime.now().difference(sentAt).inMilliseconds,
      });
      _applyRefresh(user, res, issued: sentAt);
      return true;
    } catch (_) {
      return false; // the connection broke, there is no answer
    }
  }

  String? _lastPostError;

  Future<String?> _refreshLogin({bool force = false}) async {
    User? loginUser = _user.user;
    if (loginUser == null) return null;

    Map<String, String> headers = {
      "content-type": "application/x-www-form-urlencoded; charset=UTF-8",
      "accept": "*/*",
      "user-agent": _roleUserAgent ?? "",
    };

    if (_settings.presentationMode) {
      print("DEBUG: refreshLogin: ${loginUser.id}");
    } else {
      print("DEBUG: refreshLogin: ${loginUser.id} ${loginUser.name}");
    }

    refreshToken ??= loginUser.refreshToken;

    if (!force && !DateTime.now().isAfter(loginUser.accessTokenExpire)) {
      return 'success';
    }

    final late = _late[loginUser.id];
    if (late != null &&
        await late.timeout(_lateGrace, onTimeout: () => false)) {
      return 'success';
    }

    if (refreshToken != null) {
      Map? res = await _postRefresh(
          loginUser, loginUser.refreshToken, headers, force ? "401" : "lejart");
      var result = refreshResult(res);
      if (result == 'refresh_token_expired') {
        final stored = await TokenVault.restore(loginUser.id, {});
        final newer = newerRefreshToken(
            sent: loginUser.refreshToken,
            stored: stored.row["refresh_token"]?.toString());
        if (newer != null) {
          print("refresh token rotated by a background run, retrying");
          refreshToken = newer;
          loginUser.refreshToken = newer;
          res = await _postRefresh(loginUser, newer, headers, "ujraprobal");
          result = refreshResult(res);
        }
      }
      if (result == 'refresh_token_expired') {
        print("invalid refresh token (invalid_grant)");
        // The account stays (the user may want its stored data); the status
        // bar asks them to log in again.
        _status.markSessionExpired(loginUser.id);
        return result;
      }
      if (result == 'success' && res != null) {
        _applyRefresh(loginUser, res, issued: DateTime.now());
        print('successful refresh');

        return 'success';
      } else {
        return null;
      }
    } else {
      return null;
    }

    // return null;
  }

  /// Takes over and stores the login from a successful refresh answer.
  void _applyRefresh(User user, Map res, {required DateTime issued}) {
    _status.clearSessionExpired(user.id);
    user.accessToken = res["access_token"];
    user.accessTokenExpire =
        issued.add(Duration(seconds: (res["expires_in"] - 30)));
    if (res.containsKey("refresh_token")) {
      user.refreshToken = res["refresh_token"];
    }
    // The user may have switched accounts since the request.
    if (_user.user?.id == user.id) {
      accessToken = user.accessToken;
      refreshToken = user.refreshToken;
      if (res.containsKey("id_token")) idToken = res["id_token"];
    }
    final stored = TokenLog.fingerprint(user.refreshToken);
    // Signed out while the refresh was running: storing would bring the
    // account back.
    if (_user.getUsers().any((u) => u.id == user.id)) {
      _database.store.storeUser(user).then(
          (_) => TokenLog.add("mentve", {"rt": stored}),
          onError: (Object e) => TokenLog.add(
              "mentes-hiba", {"rt": stored, "hiba": e.runtimeType}));
    }
    _user.refresh();
  }

  /// Ends [account]'s login at KRÉTA too, not only on this phone: revokes its
  /// refresh token. Call it after the account was taken out of [UserProvider]
  /// and before it is deleted from the database (the tokens are read there).
  ///
  /// Returns without waiting for KRÉTA, so signing out also works offline; the
  /// token then simply stays valid until it expires.
  Future<void> signOut(User account) async {
    if (account.isDemo) return;

    // The next account must not go on with this one's token.
    if (accessToken == account.accessToken) {
      accessToken = null;
      refreshToken = null;
      idpApplicationCookie = null;
    }

    final refreshing = _refreshing[account.id];
    final stored = await TokenVault.restore(account.id, {});
    final tokens = {
      account.refreshToken,
      stored.row["refresh_token"]?.toString() ?? "",
    };
    unawaited(() async {
      // A refresh in flight would bring a new token after the revocation.
      if (refreshing != null) {
        await refreshing;
        tokens.add(account.refreshToken);
      }
      for (final token in tokens.where((t) => t.isNotEmpty)) {
        await _revoke(token);
      }
    }());
  }

  Future<void> _revoke(String token) async {
    String status;
    try {
      final res = await client
          .post(Uri.parse(KretaAPI.logout),
              headers: {
                "content-type": "application/x-www-form-urlencoded",
                if (userAgent != null) "user-agent": userAgent!,
              },
              body: User.logoutBody(refreshToken: token))
          .timeout(requestTimeout);
      status = "${res.statusCode}";
    } catch (e) {
      status = "nincs-valasz(${e.runtimeType})";
    }
    TokenLog.add(
        "kijelentkezes", {"rt": TokenLog.fingerprint(token), "http": status});
  }
}
