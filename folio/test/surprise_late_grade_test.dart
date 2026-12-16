import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/ui/filter/widgets/grades.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';

Grade g(String id, DateTime written) => Grade.fromJson({
      "Uid": id,
      "SzamErtek": 5,
      "SulySzazalekErteke": 100,
      "Tipus": {"Nev": "evkozi_jegy_ertekeles"},
      "KeszitesDatuma": written.toUtc().toIso8601String(),
      "RogzitesDatuma": written.toUtc().toIso8601String(),
    });

void main() {
  final lessonTime = DateTime(2026, 12, 16, 10);
  final opened = DateTime(2026, 12, 16, 12); // user opened grades
  final evening = DateTime(2026, 12, 16, 18); // grade became visible

  test('a grade entered earlier but visible later is still new', () {
    final old = [g("a", DateTime(2026, 12, 1))];
    final fresh = [g("a", DateTime(2026, 12, 1)), g("ikt", lessonTime)];
    expect(isNewGrade(fresh[1], opened), isFalse); // the bug
    GradeProvider.markFirstSeen(fresh, old, opened, evening);
    expect(fresh[1].arrived, evening);
    expect(isNewGrade(fresh[1], opened), isTrue);
    expect(isNewGrade(fresh[0], opened), isFalse);
  });

  test('the mark survives a restart and the next fetch', () {
    final first = [g("a", DateTime(2026, 12, 1)), g("ikt", lessonTime)];
    GradeProvider.markFirstSeen(
        first, [g("a", DateTime(2026, 12, 1))], opened, evening);
    final restored = (jsonDecode(jsonEncode(first.map((e) => e.json).toList()))
            as List)
        .map((e) => Grade.fromJson(e))
        .toList();
    expect(restored[1].firstSeen, evening);
    final next = [g("a", DateTime(2026, 12, 1)), g("ikt", lessonTime)];
    GradeProvider.markFirstSeen(next, restored, evening, DateTime(2026, 12, 17));
    expect(next[1].arrived, evening);
  });

  test('first login marks nothing', () {
    final fresh = [g("ikt", lessonTime)];
    GradeProvider.markFirstSeen(fresh, [], opened, evening);
    expect(fresh[0].firstSeen, isNull);
  });

  test('a grade newer than the last opening is left alone', () {
    final fresh = [g("a", DateTime(2026, 12, 1)), g("new", evening)];
    GradeProvider.markFirstSeen(
        fresh, [g("a", DateTime(2026, 12, 1))], opened, DateTime(2026, 12, 17));
    expect(fresh[1].firstSeen, isNull);
    expect(fresh[1].arrived, evening);
  });
}
