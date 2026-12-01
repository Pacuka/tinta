import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:folio/helpers/token_log.dart';

/// Login secrets kept out of the SQLite database, in the platform's secure
/// storage (Android Keystore, iOS Keychain).
///
/// The `users` table then holds empty strings in these columns. Accounts
/// stored by older versions are moved over on the next load. If the secure
/// storage fails on a device, the secrets simply stay in the database, so
/// nobody gets logged out by this.
class TokenVault {
  /// Columns of the `users` table that hold login secrets.
  static const secretColumns = [
    "access_token",
    "refresh_token",
    "idp_application",
    "idp_remember_browser",
  ];

  static SecretStore store = _PlatformStore();

  static String _key(String userId) => "tinta_login_$userId";

  /// Moves the secrets of [row] into secure storage and returns the row to
  /// write to the database (secrets blanked). On failure [row] is returned
  /// unchanged.
  static Future<Map<String, dynamic>> stash(
      String userId, Map<String, dynamic> row) async {
    final secrets = {for (final c in secretColumns) c: row[c] ?? ""};
    try {
      await store.write(_key(userId), jsonEncode(secrets));
    } catch (e) {
      debugPrint("TokenVault: secure storage write failed (${e.runtimeType})");
      TokenLog.add("tar-iras-hiba", {"hiba": e.runtimeType});
      return row;
    }
    return {...row, for (final c in secretColumns) c: ""};
  }

  /// Fills the secrets of a database [row] from secure storage. A row that
  /// still has secrets in it (older version) is returned as is, and
  /// `needsMigration` tells whether the caller should re-store it.
  static Future<({Map<String, dynamic> row, bool needsMigration})> restore(
      String userId, Map<String, dynamic> row) async {
    final hasInlineSecrets =
        secretColumns.any((c) => (row[c] ?? "").toString().isNotEmpty);
    if (hasInlineSecrets) return (row: row, needsMigration: true);
    try {
      final raw = await store.read(_key(userId));
      if (raw == null) return (row: row, needsMigration: false);
      final secrets = (jsonDecode(raw) as Map).cast<String, dynamic>();
      return (
        row: {...row, for (final c in secretColumns) c: secrets[c] ?? ""},
        needsMigration: false,
      );
    } catch (e) {
      debugPrint("TokenVault: secure storage read failed (${e.runtimeType})");
      TokenLog.add("tar-olvasas-hiba", {"hiba": e.runtimeType});
      return (row: row, needsMigration: false);
    }
  }

  static Future<void> remove(String userId) async {
    try {
      await store.delete(_key(userId));
    } catch (_) {}
  }
}

/// Storage backend, replaceable in tests.
abstract class SecretStore {
  Future<void> write(String key, String value);
  Future<String?> read(String key);
  Future<void> delete(String key);
}

class _PlatformStore implements SecretStore {
  // resetOnError: false, so a Keystore problem surfaces as an error (and the
  // database fallback kicks in) instead of silently wiping the secrets.
  //
  // iOS: first_unlock, so the tokens can be read while the phone is locked
  // (background refresh, Live Activity). With the old default ("unlocked")
  // a background launch on a locked iPhone could not read them, the app
  // came up with an empty login and the user had to log in again.
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  // Items written by 1.8.0 and earlier on iOS (plugin default). The
  // pinned iOS plugin only finds an item with the accessibility it was
  // written with, so these are looked up here and moved over once.
  static const _legacyIos = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked),
  );

  static bool get _isIos =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Future<void> write(String key, String value) async {
    if (_isIos) {
      // An old-style item with the same key would make the add fail.
      try {
        await _legacyIos.delete(key: key);
      } catch (_) {}
    }
    await _storage.write(key: key, value: value);
  }

  @override
  Future<String?> read(String key) async {
    final value = await _storage.read(key: key);
    if (value != null || !_isIos) return value;
    final old = await _legacyIos.read(key: key);
    if (old != null) {
      try {
        await write(key, old);
      } catch (_) {
        // Never lose the login: put the old item back if the move failed.
        try {
          await _legacyIos.write(key: key, value: old);
        } catch (_) {}
      }
    }
    return old;
  }

  @override
  Future<void> delete(String key) async {
    await _storage.delete(key: key);
    if (_isIos) {
      try {
        await _legacyIos.delete(key: key);
      } catch (_) {}
    }
  }
}
