import 'package:flutter_test/flutter_test.dart';
import 'package:folio/ui/filter/widgets/grades.dart';
import 'package:folio_kreta_api/models/category.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio_kreta_api/models/teacher.dart';

Grade _g(String id, DateTime date, DateTime written,
        {int v = 4, int weight = 100}) =>
    Grade(
      id: id,
      date: date,
      value: GradeValue(v, "", "", weight),
      teacher: Teacher(id: "t", name: "Kiss Anna"),
      description: "",
      type: GradeType.midYear,
      groupId: "",
      subject: GradeSubject(
          id: "m", category: Category.fromJson({}), name: "Matematika"),
      mode: Category.fromJson({}),
      writeDate: written,
      seenDate: DateTime(0),
      form: "",
    );

void main() {
  final lastSeen = DateTime(2026, 12, 14, 8, 0);

  test('backdated grade entered after last visit is still a surprise', () {
    // KRÉTA: KeszitesDatuma = yesterday midnight, RogzitesDatuma = now.
    final g = _g("a", DateTime(2026, 12, 13), DateTime(2026, 12, 14, 10, 0));
    expect(isNewGrade(g, lastSeen), isTrue);
    expect(getNewWidgets([g], lastSeen).length, 1);
    expect(getWidgets([g], lastSeen), isEmpty);
  });

  test('grade entered before last visit is not new', () {
    final g = _g("b", DateTime(2026, 12, 14), DateTime(2026, 12, 14, 7, 0));
    expect(isNewGrade(g, lastSeen), isFalse);
    expect(getNewWidgets([g], lastSeen), isEmpty);
    expect(getWidgets([g], lastSeen).length, 1);
  });

  test('missing write date falls back to the grade date', () {
    final g = _g("c", DateTime(2026, 12, 14, 9), DateTime(0));
    expect(isNewGrade(g, lastSeen), isTrue);
  });

  test('text-only grades are never hidden', () {
    final g =
        _g("d", DateTime(2026, 12, 14, 9), DateTime(2026, 12, 14, 9), v: 0);
    expect(isNewGrade(g, lastSeen), isFalse);
    expect(getWidgets([g], lastSeen).length, 1);
  });

  test('0% weighted grade is shown, not lost between the two lists', () {
    final g = _g("f", DateTime(2026, 12, 14, 9), DateTime(2026, 12, 14, 9),
        weight: 0);
    expect(
        getNewWidgets([g], lastSeen).length + getWidgets([g], lastSeen).length,
        1);
  });

  test('no last-seen date: nothing is a surprise', () {
    final g = _g("e", DateTime(2026, 12, 14, 9), DateTime(2026, 12, 14, 9));
    expect(isNewGrade(g, null), isFalse);
  });
}
