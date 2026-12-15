import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/helpers/settings_backup.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/models/user.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Automatic settings backup (1.9, Roli: "ne nekem kelljen fájlba menteni").
///
/// The same content as the manual backup file (no grades, no login, see
/// settings_backup.dart), kept on the phone only, never in a cloud:
/// - iPhone: the Keychain, this device only (not iCloud Keychain). It stays
///   after the app is deleted, so a reinstall can offer it back.
/// - Android 10+: Downloads/Tinta/tinta-mentes-auto.json via MediaStore. A
///   reinstalled app can't read it by itself, the user picks it.
/// Saved when the app goes to the background; turning the switch off
/// deletes the saved copy.
class AutoBackup {
  AutoBackup._();

  static const _key = 'tinta_auto_backup';
  static const _channel = MethodChannel('app.zan1456.folio/auto_backup');
  static const _secure = FlutterSecureStorage(
      iOptions: IOSOptions(synchronizable: false));

  /// Keychain items have a practical size limit: a big profile picture is
  /// left out there (it is still in the manual file).
  static const _maxPictureChars = 200000;

  /// Where the copy goes, for the settings text.
  static bool get isIos => !kIsWeb && Platform.isIOS;
  static bool get isAndroid => !kIsWeb && Platform.isAndroid;

  static Future<bool> supported() async {
    if (isIos) return true;
    if (isAndroid) {
      try {
        return await _channel.invokeMethod<bool>('supported') ?? false;
      } catch (_) {
        return false;
      }
    }
    return false;
  }

  /// Writes the backup if the switch is on (never for the demo account).
  static Future<bool> save(DatabaseProvider database,
      SettingsProvider settings, String? userId) async {
    if (!settings.autoBackup || userId == null || userId == demoUserId) {
      return false;
    }
    try {
      final package = await PackageInfo.fromPlatform();
      final backup = await exportBackup(database,
          userId: userId, appVersion: package.version);
      if (isIos) {
        final profile = backup['profile'] as Map;
        if ((profile['picture'] as String).length > _maxPictureChars) {
          profile['picture'] = '';
        }
        await _secure.write(key: _key, value: jsonEncode(backup));
        return true;
      }
      if (isAndroid) {
        return await _channel.invokeMethod<bool>(
                'write', {'json': jsonEncode(backup)}) ??
            false;
      }
    } catch (e) {
      debugPrint('AutoBackup: save failed (${e.runtimeType})');
    }
    return false;
  }

  /// iPhone: the copy left by an earlier install, if any.
  static Future<Map<String, dynamic>?> find() async {
    if (!isIos) return null;
    try {
      final raw = await _secure.read(key: _key);
      return raw == null ? null : parseBackup(raw);
    } catch (_) {
      return null;
    }
  }

  /// Deletes the saved copy (switch turned off).
  static Future<void> clear() async {
    try {
      if (isIos) await _secure.delete(key: _key);
      if (isAndroid) await _channel.invokeMethod('delete');
    } catch (_) {}
  }
}
