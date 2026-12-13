import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/grade_export.dart';
import 'package:folio_kreta_api/models/category.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio_kreta_api/models/teacher.dart';

Grade _g(DateTime d, int v, String subject, String topic,
        {GradeType type = GradeType.midYear, String? renamed}) =>
    Grade(
      id: "$d$v",
      date: d,
      value: GradeValue(v, "", "", 100),
      teacher: Teacher(id: "t", name: "Kiss Anna"),
      description: topic,
      type: type,
      groupId: "",
      subject: GradeSubject(
          id: subject,
          category: Category.fromJson({}),
          name: subject,
          renamedTo: renamed),
      mode: Category.fromJson({}),
      writeDate: d,
      seenDate: d,
      form: "",
    );

void main() {
  test('header, sorted rows, BOM, quoting', () {
    final csv = gradesCsv([
      _g(DateTime(2026, 10, 5), 4, "Matematika", 'Témazáró; "nagy"'),
      _g(DateTime(2026, 9, 12), 5, "Fizika", "Szóbeli", renamed: "Fizi"),
      _g(DateTime(2026, 9, 1), 2, "Kamu", "", type: GradeType.ghost),
    ]);
    final lines = csv.trim().split('\n');
    expect(csv.startsWith('﻿'), isTrue);
    expect(lines.length, 3);
    expect(lines[0], 'Dátum;Tantárgy;Jegy;Súly (%);Típus;Téma;Tanár');
    expect(lines[1], '2026.09.12.;Fizi;5;100;Évközi;Szóbeli;Kiss Anna');
    expect(lines[2],
        '2026.10.05.;Matematika;4;100;Évközi;"Témazáró; ""nagy""";Kiss Anna');
  });

  test('formula-looking text is not run by Excel', () {
    final csv = gradesCsv([
      _g(DateTime(2026, 10, 5), 4, "Matematika", "=HYPERLINK(1)"),
      _g(DateTime(2026, 10, 6), 5, "Fizika", "- röpdolgozat"),
    ]);
    final lines = csv.trim().split('\n');
    expect(lines[1], contains(";'=HYPERLINK(1);"));
    expect(lines[2], contains(";'- röpdolgozat;"));
  });

  test('quarter grades get a type label', () {
    final csv = gradesCsv(
        [_g(DateTime(2026, 10, 5), 4, "Matematika", "", type: GradeType.firstQ)]);
    expect(csv.trim().split('\n')[1], contains(';Negyedéves;'));
  });
}
