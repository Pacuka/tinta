import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/break_greeting.dart';
import 'package:folio/helpers/timetable_insights.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/models/school_calendar.dart';
import 'package:intl/date_symbol_data_local.dart';

String _iso(DateTime d) => d.toIso8601String();

Lesson _lesson(DateTime start, DateTime end) => Lesson.fromJson({
      "Uid": "L${_iso(start)}",
      "Datum": _iso(DateTime(start.year, start.month, start.day)),
      "KezdetIdopont": _iso(start),
      "VegIdopont": _iso(end),
      "Oraszam": 1,
      "Tantargy": {"Uid": "S-Matek", "Nev": "Matematika"},
    });

Lesson _breakDay(DateTime day) => Lesson.fromJson({
      "Uid": "B${_iso(day)}",
      "Datum": _iso(day),
      "KezdetIdopont": _iso(day),
      "VegIdopont": _iso(day),
      "Nev": "Téli szünet (Nem órarendi nap)",
    });

// Téli szünet 2026: Mon Dec 21 - Fri Jan 1, KRÉTA style (one entry a day),
// school again on Mon Jan 4.
List<SchoolCalendarDay> _winter() => [
      SchoolCalendarDay(date: DateTime(2026, 12, 18), type: "tanitasi_nap"),
      for (var d = DateTime(2026, 12, 21);
          !d.isAfter(DateTime(2027, 1, 1));
          d = d.add(const Duration(days: 1)))
        if (d.weekday <= 5)
          SchoolCalendarDay(
              date: d, type: "teli_szunet", typeDesc: "Téli szünet"),
      SchoolCalendarDay(date: DateTime(2027, 1, 4), type: "tanitasi_nap"),
    ];

void main() {
  setUpAll(() => initializeDateFormatting('hu'));

  final items = buildSchoolCalendar(_winter());
  final fri = DateTime(2026, 12, 18);
  final lessons = [
    _lesson(fri.add(const Duration(hours: 8)), fri.add(const Duration(hours: 9))),
    _lesson(fri.add(const Duration(hours: 12)),
        fri.add(const Duration(hours: 12, minutes: 45))),
  ];

  test('date suffixes follow the ordinal', () {
    expect([1, 2, 3, 4, 5, 6, 8, 10, 11, 12, 13, 20, 21, 23, 30, 31].map(dateSuffix),
        ["1-jén", "2-án", "3-án", "4-én", "5-én", "6-án", "8-án", "10-én",
         "11-én", "12-én", "13-án", "20-án", "21-én", "23-án", "30-án", "31-én"]);
  });

  test('greets after the last lesson of the last day', () {
    final g = breakGreeting(
        items: items,
        lessons: lessons,
        now: fri.add(const Duration(hours: 12, minutes: 50)),
        firstName: "Botond")!;
    expect(g.title, "Kellemes téli szünetet, Botond! 🎄");
    expect(g.body, "Január 4-én folytatjuk.");
    expect(g.key, DateTime(2026, 12, 21).toIso8601String());
  });

  test('not during the last lesson, not on other days', () {
    expect(
        breakGreeting(
            items: items,
            lessons: lessons,
            now: fri.add(const Duration(hours: 12, minutes: 10))),
        isNull);
    final thu = DateTime(2026, 12, 17);
    expect(
        breakGreeting(items: items, lessons: [
          _lesson(thu.add(const Duration(hours: 8)),
              thu.add(const Duration(hours: 9)))
        ], now: thu.add(const Duration(hours: 15))),
        isNull);
  });

  test('no name for parents', () {
    final g = breakGreeting(
        items: items,
        lessons: lessons,
        now: fri.add(const Duration(hours: 14)))!;
    expect(g.title, "Kellemes téli szünetet! 🎄");
  });

  test('break card shows the whole break from Tanév rendje', () {
    // Only the second week of the break is loaded (Dec 28 - Jan 1).
    final days = [
      for (var i = 0; i < 5; i++)
        [_breakDay(DateTime(2026, 12, 28).add(Duration(days: i)))]
    ];
    final s = breakSpanFor(days, 0, DateTime(2026, 12, 28), calendar: items);
    expect(s.first, DateTime(2026, 12, 21));
    expect(s.last, DateTime(2027, 1, 3));
  });
}
