import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/settings_backup.dart';

void main() {
  final settingsRow = {
    'language': 'hu',
    'accent_color': 16,
    'compact_timetable': 1,
    'premium_token': 'SECRET',
    'cloud_sync_token': 'SECRET2',
    'x_filc_id': 'device-id',
    'calendar_sync_id': 'cal-7',
    'presentation_mode': 1,
  };

  test('backup leaves out secrets and device ids, keeps the rest', () {
    final b = buildBackup(
      settingsRow: settingsRow,
      userRow: {'nickname': 'Bence', 'picture': 'AAA', 'access_token': 'TOK'},
      userDataRow: {
        'renamed_subjects': '{"x":"y"}',
        'grades': '[...]',
        'hidden_lessons': '',
      },
      appVersion: '1.9.0',
      now: DateTime(2026, 12, 15),
    );
    final text = jsonEncode(b);
    expect(text.contains('SECRET'), isFalse);
    expect(text.contains('TOK'), isFalse);
    expect(text.contains('device-id'), isFalse);
    expect(text.contains('cal-7'), isFalse);
    expect(text.contains('grades'), isFalse);
    expect(b['settings'], {
      'language': 'hu',
      'accent_color': 16,
      'compact_timetable': 1,
    });
    expect(b['profile'], {'nickname': 'Bence', 'picture': 'AAA'});
    expect(b['user_data'], {'renamed_subjects': '{"x":"y"}'});
  });

  test('parse round trip, and rejects other files', () {
    final b = buildBackup(settingsRow: settingsRow, appVersion: '1.9.0');
    expect(parseBackup(jsonEncode(b))['format'], backupFormat);
    expect(() => parseBackup('{"a":1}'), throwsA(isA<BackupFormatException>()));
    expect(() => parseBackup('not json'),
        throwsA(isA<BackupFormatException>()));
  });

  test('merge keeps skipped and unknown columns, ignores wrong types', () {
    final current = {
      'language': 'hu',
      'compact_timetable': 0,
      'premium_token': 'MINE',
      'font_family': '',
    };
    final merged = mergeSettings(current, {
      'language': 'en',
      'compact_timetable': 1,
      'premium_token': 'THEIRS',
      'from_newer_app': 5,
      'font_family': 3,
    });
    expect(merged, {
      'language': 'en',
      'compact_timetable': 1,
      'premium_token': 'MINE',
      'font_family': '',
    });
  });

  test('loading a backup skips the Live Activity intro, turns nothing on', () {
    final merged = mergeSettings({
      'unseen_new_features': '["live_activity_consent","onboarding"]',
      'live_activity_consent_accepted': 0,
    }, {
      'live_activity_consent_accepted': 1,
    });
    expect(merged['unseen_new_features'], '["onboarding"]');
    expect(merged['live_activity_consent_accepted'], 0);
  });
}
