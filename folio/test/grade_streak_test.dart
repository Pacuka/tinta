import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/grade_streak.dart';
import 'package:folio_kreta_api/models/category.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio_kreta_api/models/teacher.dart';

int _n = 0;

/// [day]: a jegy napja (decemberben), a beírás ugyanaznap [hour]-kor.
Grade _g(int v, int day,
        {int hour = 10,
        GradeType type = GradeType.midYear,
        bool percentage = false}) =>
    Grade(
      id: "${_n++}",
      date: DateTime(2026, 12, day),
      value: GradeValue(v, "", "", 100, percentage: percentage),
      teacher: Teacher(id: "t", name: "Kiss Anna"),
      description: "",
      type: type,
      groupId: "",
      subject: GradeSubject(
          id: "m", category: Category.fromJson({}), name: "Matematika"),
      mode: Category.fromJson({}),
      writeDate: DateTime(2026, 12, day, hour),
      seenDate: DateTime(0),
      form: "",
    );

void main() {
  test('jegy nélkül nincs sorozat', () {
    expect(GradeStreak.of([]), GradeStreak.none);
    expect(GradeStreak.none.isActive, isFalse);
  });

  test('az egymást követő ötösöket számolja, a nem ötös megszakítja', () {
    final s = GradeStreak.of([
      _g(4, 1),
      _g(5, 2),
      _g(5, 3),
      _g(5, 4),
      _g(5, 5),
      _g(5, 8),
    ]);
    expect(s.fives, 5);
    expect(s.isActive, isTrue);
  });

  test('a legújabb jegy nem ötös: nincs sorozat', () {
    final s = GradeStreak.of([_g(5, 1), _g(5, 2), _g(3, 3)]);
    expect(s, GradeStreak.none);
  });

  test('a napok a sorozat különböző napjai: 8 ötös 5 napon', () {
    final s = GradeStreak.of([
      _g(2, 1),
      _g(5, 2, hour: 8), _g(5, 2, hour: 9),
      _g(5, 3),
      _g(5, 4, hour: 8), _g(5, 4, hour: 9), _g(5, 4, hour: 11),
      _g(5, 7),
      _g(5, 8),
    ]);
    expect(s, const GradeStreak(fives: 8, days: 5));
  });

  test('a beírás ideje dönt, nem a lista sorrendje', () {
    final s = GradeStreak.of([_g(5, 3), _g(1, 4), _g(5, 2)]);
    expect(s.fives, 0);
  });

  test('szöveges, százalékos és félévi jegy nem szakít, nem is számít', () {
    final s = GradeStreak.of([
      _g(5, 1),
      _g(0, 2), // szöveges
      _g(85, 3, percentage: true),
      _g(4, 4, type: GradeType.halfYear),
      _g(5, 5),
    ]);
    expect(s, const GradeStreak(fives: 2, days: 2));
  });

  test('egyetlen ötös még nem aktív sorozat', () {
    final s = GradeStreak.of([_g(3, 1), _g(5, 2)]);
    expect(s.fives, 1);
    expect(s.isActive, isFalse);
  });
}
