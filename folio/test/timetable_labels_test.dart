import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/timetable_labels.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting());

  List<String> week(String locale) => [
        for (var d = 9; d <= 15; d++)
          dayTabLabel(DateTime(2026, 11, d), locale),
      ];

  test('Hungarian days are not cut in half', () {
    final days = ['H', 'K', 'Sze', 'Cs', 'P', 'Szo', 'V'];
    expect(week('hu'), days);
    expect(week('hu_HU'), days);
  });

  test('other languages keep the first letter', () {
    expect(week('en'), ['M', 'T', 'W', 'T', 'F', 'S', 'S']);
    expect(week('de'), ['M', 'D', 'M', 'D', 'F', 'S', 'S']);
  });

  Lesson lesson(int index) {
    final start = DateTime(2026, 11, 11, 7 + index);
    return Lesson.fromJson({
      'Uid': 'L$index',
      'Datum': start.toIso8601String(),
      'KezdetIdopont': start.toIso8601String(),
      'VegIdopont': start.add(const Duration(minutes: 45)).toIso8601String(),
      'Oraszam': index,
      'Tantargy': {'Uid': 'S', 'Nev': 'Matematika'},
    });
  }

  test('a late day still has a row for its last lesson', () {
    expect(
      lessonRowCount([
        [for (var i = 1; i <= 5; i++) lesson(i)],
        [for (var i = 3; i <= 8; i++) lesson(i)],
      ]),
      8,
    );
    expect(lessonRowCount([]), 0);
  });
}
