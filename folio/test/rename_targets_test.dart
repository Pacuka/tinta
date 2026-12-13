import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/rename_targets.dart';
import 'package:folio_kreta_api/models/category.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio_kreta_api/models/teacher.dart';

GradeSubject sub(String id, String name) =>
    GradeSubject(id: id, name: name, category: Category(id: '', name: ''));

void main() {
  final matek = sub('MAT', 'matematika');
  final rajz = sub('RAJ', 'rajz');
  final kovacs = Teacher.fromString('Kovács Anna');
  final nagy = Teacher.fromString('Nagy Béla');
  final nobody = Teacher.fromString('');

  test('subjects without a grade (only in timetable) are listed', () {
    final t = collectRenameTargets([(matek, kovacs), (rajz, nagy)]);
    expect(t.map((e) => e.subject.id), ['MAT', 'RAJ']);
  });

  test('same subject + teacher is listed once', () {
    final t = collectRenameTargets([(matek, kovacs), (matek, kovacs)]);
    expect(t, hasLength(1));
  });

  test('a subject with two teachers gets two rows', () {
    final t = collectRenameTargets([(matek, nagy), (matek, kovacs)]);
    expect(t.map((e) => e.teacher.name), ['Kovács Anna', 'Nagy Béla']);
  });

  test('teacherless row only if the subject has no teacher anywhere', () {
    expect(collectRenameTargets([(matek, nobody), (matek, kovacs)]),
        hasLength(1));
    final t = collectRenameTargets([(rajz, nobody)]);
    expect(t.single.teacher.name, '');
  });

  test('empty subjects are skipped', () {
    expect(collectRenameTargets([(sub('', ''), kovacs)]), isEmpty);
  });
}
