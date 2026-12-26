import 'package:flutter_test/flutter_test.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/models/week.dart';
import 'package:folio_mobile_ui/pages/absences/absences_page.dart';

Lesson _lesson(int index, DateTime start) => Lesson.fromJson({
      "Uid": "L$index",
      "Datum": DateTime(start.year, start.month, start.day).toIso8601String(),
      "KezdetIdopont": start.toIso8601String(),
      "VegIdopont": start.add(const Duration(minutes: 45)).toIso8601String(),
      "Oraszam": index,
      "TeremNeve": "1",
      "Tantargy": {"Uid": "S", "Nev": "Tárgy"},
    });

void main() {
  test('lessons that have not started do not count as held', () {
    final past = _lesson(1, DateTime(2026, 11, 9, 8));
    final next = _lesson(2, DateTime(2026, 11, 16, 8));
    expect(lessonsHeldBy([past, next], DateTime(2026, 11, 13)), [past]);
  });

  test('a lesson counts from its start', () {
    final now = _lesson(1, DateTime(2026, 11, 9, 8));
    expect(lessonsHeldBy([now], DateTime(2026, 11, 9, 8)), [now]);
  });

  group('the school weeks before', () {
    Future<List<DateTime>> asked(DateTime now, bool Function(Week) school) async {
      final weeks = <Week, List<Lesson>>{};
      final out = <DateTime>[];
      await loadSchoolWeeksBefore(now, get: (w) => weeks[w], fetch: (w) async {
        out.add(w.start);
        weeks[w] = school(w) ? [_lesson(1, w.start)] : [];
      });
      return [for (final d in out) DateTime(d.year, d.month, d.day)];
    }

    test('normally two', () async {
      expect(await asked(DateTime(2026, 11, 18), (_) => true),
          [DateTime(2026, 11, 9), DateTime(2026, 11, 2)]);
    });

    test('after the winter break it steps over the empty weeks', () async {
      final got = await asked(DateTime(2027, 1, 4),
          (w) => w.start.isBefore(DateTime(2026, 12, 19)));
      expect(got.last, DateTime(2026, 12, 7));
      expect(got, hasLength(4));
    });

    test('KRÉTA break entries are not lessons', () async {
      final weeks = <Week, List<Lesson>>{};
      await loadSchoolWeeksBefore(DateTime(2027, 1, 4), get: (w) => weeks[w],
          fetch: (w) async {
        weeks[w] = w.start.isBefore(DateTime(2026, 12, 19))
            ? [_lesson(1, w.start)]
            : [
                Lesson.fromJson({
                  "Uid": "b",
                  "Nev": "Téli szünet (Nem órarendi nap)",
                  "Datum": w.start.toIso8601String(),
                  "KezdetIdopont": w.start.toIso8601String(),
                  "VegIdopont": w.start.toIso8601String(),
                })
              ];
      });
      expect(weeks, hasLength(4));
    });

    test('in the summer it stops', () async {
      expect(await asked(DateTime(2027, 8, 10), (_) => false), hasLength(5));
    });
  });
}
