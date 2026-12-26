import 'dart:convert';

import 'package:folio/api/providers/database_provider.dart';

/// Settings + profile picture backup to a file (Roli's idea, 1.9).
///
/// The file holds the app settings, the selected account's nickname and
/// profile picture, and its own customisations (renamed subjects/teachers/
/// rooms, subject icons and colours, hidden lessons, roundings, lesson
/// descriptions). Never KRÉTA data, never login tokens or device-bound ids.

const backupFormat = 'tinta-mentes';
const backupVersion = 1;

/// Settings columns that are left out: secrets, ids of this device or of the
/// old reFilc servers, and things that need a fresh permission prompt on a new
/// phone (calendar).
const backupSkippedSettings = {
  'x_filc_id',
  'premium_scopes',
  'premium_token',
  'premium_login',
  'plus_session_id',
  'last_account_id',
  'cloud_sync_enabled',
  'cloud_sync_token',
  'local_updated_at',
  'calendar_id',
  'calendar_sync',
  'calendar_sync_id',
  'presentation_mode',
  'live_activity_consent_accepted',
  'unseen_new_features',
  'config',
  'auto_backup',
};

/// The selected account's own customisations (user_data columns).
const backupUserDataColumns = [
  'renamed_subjects',
  'renamed_teachers',
  'subject_icons',
  'subject_colors',
  'renamed_rooms',
  'hidden_lessons',
  'roundings',
  'custom_lesson_desc',
];

/// Builds the backup map from raw database rows.
Map<String, dynamic> buildBackup({
  required Map settingsRow,
  Map? userRow,
  Map? userDataRow,
  required String appVersion,
  DateTime? now,
}) {
  final settings = <String, dynamic>{};
  settingsRow.forEach((k, v) {
    if (!backupSkippedSettings.contains(k)) settings['$k'] = v;
  });
  final userData = <String, dynamic>{};
  for (final c in backupUserDataColumns) {
    final v = userDataRow?[c];
    if (v is String && v.isNotEmpty) userData[c] = v;
  }
  return {
    'format': backupFormat,
    'version': backupVersion,
    'app': appVersion,
    'created': (now ?? DateTime.now()).toIso8601String(),
    'settings': settings,
    'profile': {
      'nickname': (userRow?['nickname'] ?? '') as String,
      'picture': (userRow?['picture'] ?? '') as String,
    },
    'user_data': userData,
  };
}

class BackupFormatException implements Exception {
  @override
  String toString() => 'BackupFormatException';
}

/// Parses a backup file; throws [BackupFormatException] if it isn't one.
Map<String, dynamic> parseBackup(String text) {
  try {
    final m = jsonDecode(text);
    if (m is Map<String, dynamic> &&
        m['format'] == backupFormat &&
        m['settings'] is Map) {
      return m;
    }
  } catch (_) {}
  throw BackupFormatException();
}

/// The settings row to write: the current row, overlaid with the backed-up
/// values for columns this version knows (and does not skip). Unknown keys
/// from a newer app and values of the wrong type are ignored.
Map<String, dynamic> mergeSettings(Map current, Map backup) {
  final out = Map<String, dynamic>.from(current);
  backup.forEach((k, v) {
    if (!current.containsKey(k) || backupSkippedSettings.contains(k)) return;
    final old = current[k];
    final sameType = old == null ||
        v == null ||
        (old is num && v is num) ||
        (old is String && v is String);
    if (sameType) out['$k'] = v;
  });
  // An older backup only has the single limit: it must not be hidden by the
  // limits set here since.
  if (backup.containsKey('rounding') &&
      !backup.containsKey('rounding_limits') &&
      out.containsKey('rounding_limits')) {
    out['rounding_limits'] = '';
  }
  // Whoever has a backup already knows the app: no Live Activity intro after
  // loading it. It stays off until switched on in the settings.
  final unseen = out['unseen_new_features'];
  if (unseen is String) {
    out['unseen_new_features'] = jsonEncode(
        (jsonDecode(unseen) as List)..remove('live_activity_consent'));
  }
  return out;
}

/// Reads the backup of the account [userId] from the database.
Future<Map<String, dynamic>> exportBackup(DatabaseProvider database,
    {required String? userId, required String appVersion}) async {
  final db = database.store.db;
  final settingsRow = (await db.query('settings')).first;
  Map? userRow, userDataRow;
  if (userId != null) {
    final u = await db.query('users', where: 'id = ?', whereArgs: [userId]);
    if (u.isNotEmpty) userRow = u.first;
    final d =
        await db.query('user_data', where: 'id = ?', whereArgs: [userId]);
    if (d.isNotEmpty) userDataRow = d.first;
  }
  return buildBackup(
    settingsRow: settingsRow,
    userRow: userRow,
    userDataRow: userDataRow,
    appVersion: appVersion,
  );
}

/// Writes [backup] into the database: settings for the whole app, profile
/// and customisations to the account [userId]. The app has to reload its
/// providers afterwards (see AppRestart).
Future<void> importBackup(DatabaseProvider database, Map<String, dynamic> backup,
    {required String? userId}) async {
  final db = database.store.db;
  final current = (await db.query('settings')).first;
  await db.update(
      'settings', mergeSettings(current, backup['settings'] as Map));
  if (userId == null) return;

  final profile = backup['profile'];
  if (profile is Map) {
    final row = <String, Object?>{};
    if (profile['nickname'] is String) row['nickname'] = profile['nickname'];
    if (profile['picture'] is String) row['picture'] = profile['picture'];
    if (row.isNotEmpty) {
      await db.update('users', row, where: 'id = ?', whereArgs: [userId]);
    }
  }
  final data = backup['user_data'];
  if (data is Map) {
    final row = <String, Object?>{};
    for (final c in backupUserDataColumns) {
      if (data[c] is String) row[c] = data[c];
    }
    if (row.isNotEmpty) {
      await database.userStore.ensureUserData(userId);
      await db.update('user_data', row, where: 'id = ?', whereArgs: [userId]);
    }
  }
}
