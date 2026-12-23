import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/api/providers/wear_provider.dart';
import 'package:folio_kreta_api/models/lesson.dart';

// 2026-12-16 = Wednesday
Lesson lesson(String day, {String? substitute}) => Lesson.fromJson({
      "Uid": day,
      "Tantargy": {"Uid": "MAT", "Nev": "matematika"},
      "Nev": "matematika",
      "Oraszam": 1,
      "Datum": "${day}T00:00:00Z",
      "KezdetIdopont": "${day}T08:00:00Z",
      "VegIdopont": "${day}T08:45:00Z",
      "TanarNeve": "Kovács Anna",
      if (substitute != null) "HelyettesTanarNeve": substitute,
    });

List decode(List<Lesson> l) =>
    jsonDecode(WearProvider.lessonsJson(l, now: DateTime(2026, 12, 16)));

void main() {
  test('the widget gets the renamed subject and teacher', () {
    final l = lesson("2026-12-16");
    expect(decode([l]).single['subject'], 'matematika');
    l.subject.renamedTo = 'Matek';
    l.teacher.renamedTo = 'Anna néni';
    expect(decode([l]).single['subject'], 'Matek');
    expect(decode([l]).single['teacher'], 'Anna néni');
  });

  test('a renamed substitute teacher is shown by the own name', () {
    final l = lesson("2026-12-16", substitute: "Nagy Béla");
    // Same id as in the rename list, which is built from the plain name.
    expect(l.substituteTeacher!.id,
        Lesson.fromJson({"TanarNeve": "Nagy Béla"}).teacher.id);
    l.substituteTeacher!.renamedTo = 'Béla bá';
    expect(decode([l]).single['teacher'], 'Béla bá');
    expect(decode([l]).single['status'], 'substitution');
  });

  test('only this and next week, in order', () {
    final all = [
      lesson("2026-12-23"),
      lesson("2026-12-09"),
      lesson("2026-12-16"),
      lesson("2026-12-30"),
    ];
    expect(decode(all).map((e) => e['id']), ["2026-12-16", "2026-12-23"]);
  });
}
