import 'package:flutter_test/flutter_test.dart';
import 'package:folio_kreta_api/models/category.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio/helpers/fail_check.dart';
import 'package:folio/helpers/rounding_limits.dart';

GradeSubject _s(String id, String name, {num? rounding}) => GradeSubject(
    id: id, category: Category(id: id), name: name,
    customRounding: rounding == null ? null : RoundingLimits.uniform(rounding));

final _half = RoundingLimits.uniform(5);

void main() {
  test('a kerekítés dönt, nem a fix 2,00', () {
    final avgs = {
      _s('1', 'Fizika'): 1.45, // 0,5-ös kerekítéssel egyes
      _s('2', 'Kémia'): 1.6, // kettesre kerekedik: nem bukás
      _s('3', 'Biológia'): 4.0,
    };
    expect(failingSubjects(avgs, _half).map((s) => s.name), ['Fizika']);
  });

  test('a tárgy saját kerekítése felülírja az alapot', () {
    final avgs = {_s('1', 'Kémia', rounding: 8.0): 1.75};
    expect(failingSubjects(avgs, _half).map((s) => s.name), ['Kémia']);
  });

  test('jegy nélküli (0) tárgy nem számít bukásnak', () {
    expect(failingSubjects({_s('1', 'Rajz'): 0.0}, _half), isEmpty);
  });
}
