import 'package:flutter_test/flutter_test.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/helpers/rounding_limits.dart';
import 'package:folio/helpers/settings_backup.dart';
import 'package:folio/models/settings.dart';

void main() {
  test('minden jegynek saját határa lehet', () {
    final l = RoundingLimits.of([160, 250, 350, 467])!;
    expect(l.mark(4.67), 5);
    expect(l.mark(4.66), 4);
    expect(l.mark(3.5), 4);
    expect(l.mark(1.59), 1);
    expect(l.mark(1.6), 2);
    expect(l.mark(5), 5);
    expect(l.mark(0), 0);
    expect(l.mark(0.4), 1);
  });

  test('a régi, közös határ ugyanúgy számol', () {
    expect(RoundingLimits.uniform(5.1).mark(4.51), 5);
    expect(RoundingLimits.uniform(5.1).mark(4.5), 4);
    expect(RoundingLimits.uniform(7).mark(2.7), 3);
    expect(RoundingLimits.uniform(7).mark(2.69), 2);
    expect(RoundingLimits.uniform(5).mark(3.49), 3);
    expect(RoundingLimits.uniform(9.9).mark(3), 3);
  });

  test('csak a jegyhez illő határ jó', () {
    expect(RoundingLimits.of([150, 250, 350, 400]), isNull);
    expect(RoundingLimits.of([150, 250, 350, 501]), isNull);
    expect(RoundingLimits.of([150, 250, 350, 500]), isNotNull);
    expect(RoundingLimits.of([150, 250]), isNull);
  });

  test('tárolás: a régi alak is olvasható, a hibás nem számít', () {
    expect(RoundingLimits.parse('5.10'), RoundingLimits.uniform(5.1));
    expect(RoundingLimits.parse(8), RoundingLimits.uniform(8));
    for (final bad in [
      null,
      '',
      'abc',
      'NaN',
      '0',
      '10',
      '-3',
      '1.5;2.5',
      '1.5;2.5;x;4.5',
      '1.5;2.5;3.5;9'
    ]) {
      expect(RoundingLimits.parse(bad), isNull, reason: '$bad');
    }
    final own = RoundingLimits.of([150, 250, 350, 467])!;
    expect(own.encode(), '1.50;2.50;3.50;4.67');
    expect(RoundingLimits.uniform(5.1).encode(), '5.10');
    for (final l in [
      own,
      RoundingLimits.uniform(6.7),
      RoundingLimits.of([200, 300, 400, 500])!
    ]) {
      expect(RoundingLimits.parse(l.encode()), l);
    }
  });

  test('frissítés után a régi beállítás megmarad', () {
    final row = SettingsProvider.defaultSettings().toMap()
      ..['rounding'] = 7
      ..['rounding_limits'] = '';
    expect(
        SettingsProvider.fromMap(row, database: DatabaseProvider())
            .roundingLimits,
        RoundingLimits.uniform(7));
  });

  test('régi mentés betöltésekor az abban lévő kerekítés számít', () {
    final now = {'rounding': 5, 'rounding_limits': '1.50;2.50;3.50;4.67'};
    expect(mergeSettings(now, {'rounding': 7}),
        {'rounding': 7, 'rounding_limits': ''});
    expect(mergeSettings(now, {'theme': 1})['rounding_limits'],
        '1.50;2.50;3.50;4.67');
  });
}
