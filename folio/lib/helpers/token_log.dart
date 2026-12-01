import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

/// Local diagnostic log of login token refreshes (2026-12-01: some Android
/// users lose their login every day or two, cause unknown).
///
/// Never holds a token or a name: each token is written as a 6-character
/// fingerprint (start of its SHA-256), enough to see which token was sent,
/// which one came back and which one was stored. The file stays on the phone
/// (app-specific external folder, readable with adb), at most ~200 KB.
class TokenLog {
  static const fileName = "tinta-token-naplo.txt";
  static const _maxBytes = 200 * 1024;

  /// Who is running: "app" (open app) or "hatter" (background run without
  /// the app, own copy of the login).
  static String origin = "app";

  static String fingerprint(String? token) {
    if (token == null || token.isEmpty) return "-";
    return sha256.convert(utf8.encode(token)).toString().substring(0, 6);
  }

  static String line(DateTime time, String origin, String event,
          Map<String, Object?> fields) =>
      [
        time.toIso8601String(),
        origin,
        "pid$pid",
        event,
        for (final e in fields.entries) "${e.key}=${e.value}",
      ].join(" ");

  /// The log file (it may not exist yet); null if no folder is available.
  static Future<File?> file() async {
    try {
      // Android: app-specific external folder (readable with adb). iOS has
      // none (it throws), so the app's own support folder.
      Directory? dir;
      if (Platform.isAndroid) dir = await getExternalStorageDirectory();
      dir ??= await getApplicationSupportDirectory();
      return File("${dir.path}/$fileName");
    } catch (_) {
      return null;
    }
  }

  static Future<void> add(String event,
      [Map<String, Object?> fields = const {}]) async {
    try {
      final file = await TokenLog.file();
      if (file == null) return;
      if (await file.exists() && await file.length() > _maxBytes) {
        final text = await file.readAsString();
        await file.writeAsString(text.substring(text.length ~/ 2));
      }
      await file.writeAsString(
          "${line(DateTime.now(), origin, event, fields)}\n",
          mode: FileMode.append,
          flush: true);
    } catch (_) {
      // Diagnostics must never break the app.
    }
  }
}
