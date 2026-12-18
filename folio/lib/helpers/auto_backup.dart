import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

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
/// - Android 10+: Documents/Tinta/tinta-mentes-auto.tinta via MediaStore,
///   encrypted with a key from the KRÉTA account ([passphrase]). A
///   reinstalled app can't read it by itself (Android's rule), so after the
///   first login it asks the user to pick it.
/// Saved when the app goes to the background; turning the switch off
/// deletes the saved copy.
class AutoBackup {
  AutoBackup._();

  static const _key = 'tinta_auto_backup';
  static const _channel = MethodChannel('app.zan1456.folio/auto_backup');
  static const _secure =
      FlutterSecureStorage(iOptions: IOSOptions(synchronizable: false));

  /// Keychain items have a practical size limit: a big profile picture is
  /// left out there (it is still in the manual file).
  static const _maxPictureChars = 200000;

  /// [picture] (base64) small enough for the Keychain: a bigger one is
  /// scaled down to an avatar-sized PNG instead of being left out, so the
  /// profile picture comes back after a reinstall too. '' if it can't be.
  static Future<String> shrinkPicture(String picture) async {
    if (picture.length <= _maxPictureChars) return picture;
    try {
      final bytes = base64Decode(picture);
      for (final size in const [320, 240, 160]) {
        // width only: the height follows, the picture is not squashed
        final codec =
            await ui.instantiateImageCodec(bytes, targetWidth: size);
        final frame = await codec.getNextFrame();
        final png =
            await frame.image.toByteData(format: ui.ImageByteFormat.png);
        frame.image.dispose();
        codec.dispose();
        if (png == null) break;
        final small = base64Encode(png.buffer.asUint8List());
        if (small.length <= _maxPictureChars) return small;
      }
    } catch (_) {}
    return '';
  }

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

  /// Key material of the Android file: the same KRÉTA account (school and
  /// user name) opens it after a reinstall, nothing else does.
  static String passphrase(User user) =>
      'tinta|${user.instituteCode}|${user.username}';

  static const _magic = 'TINTAENC1\n';
  static bool isEncrypted(String text) => text.startsWith(_magic);

  /// An encrypted backup file opened with [user]'s account; null when it
  /// belongs to another account (or is damaged).
  static Future<Map<String, dynamic>?> decrypt(String text, User user) async {
    if (!isAndroid) return null;
    try {
      final json = await _channel.invokeMethod<String>(
          'decrypt', {'text': text, 'pass': passphrase(user)});
      return json == null ? null : parseBackup(json);
    } catch (_) {
      return null;
    }
  }

  /// True while the first start asks about an earlier backup: the fresh,
  /// still empty settings must not be saved over it in the meantime.
  static bool hold = false;

  /// Android: the system picker, opened in Documents › Tinta. Returns the
  /// file's text and its address, or null when nothing was picked.
  static Future<({String text, String uri})?> pickAndroid() async {
    try {
      final r = await _channel.invokeMethod<Map>('pick');
      if (r == null) return null;
      return (text: r['text'] as String, uri: r['uri'] as String);
    } catch (_) {
      return null;
    }
  }

  /// Android: keep writing the picked old file instead of a second copy.
  static Future<void> adopt(String uri) async {
    try {
      await _channel.invokeMethod('adopt', {'uri': uri});
    } catch (_) {}
  }

  /// Writes the backup if the switch is on (never for the demo account).
  static Future<bool> save(
      DatabaseProvider database, SettingsProvider settings, User? user) async {
    final userId = user?.id;
    if (hold ||
        !settings.autoBackup ||
        userId == null ||
        userId == demoUserId) {
      return false;
    }
    try {
      final package = await PackageInfo.fromPlatform();
      final backup = await exportBackup(database,
          userId: userId, appVersion: package.version);
      if (isIos) {
        final profile = backup['profile'] as Map;
        profile['picture'] =
            await shrinkPicture(profile['picture'] as String);
        await _secure.write(key: _key, value: jsonEncode(backup));
        return true;
      }
      if (isAndroid) {
        return await _channel.invokeMethod<bool>('write',
                {'json': jsonEncode(backup), 'pass': passphrase(user!)}) ??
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
