import 'package:flutter_test/flutter_test.dart';
import 'package:folio_kreta_api/models/dkt_subject_average.dart';
import 'package:folio_mobile_ui/pages/grades/graph.dart';

Map<String, Object?> _row(int? month, double? cls,
        {String id = '403177', String name = 'Magyar nyelv és irodalom'}) =>
    {
      'tantargyId': int.parse(id),
      'tantargyNev': name,
      'honap': month,
      'osztalyTantargyAtlag': cls,
      'evfolyamTantargyAtlag': cls == null ? null : cls - 0.1,
      'tanuloNev': 'Titok Tamás',
      'anyjaNeve': 'Titok Anna',
      'oktatasiAzonosito': '70000000000',
    };

void main() {
  test('parses riport/002, drops rows without month or averages', () {
    final list = DktMonthlyAverage.listFromResponse({
      'data': [
        _row(9, 3.67),
        _row(12, 3.25),
        _row(null, null, id: '403168', name: 'Iskolai esemény'),
        _row(10, null),
      ]
    });
    expect(list.length, 2);
    expect(list.first.month, 9);
    expect(list.first.classAverage, 3.67);
    // Only subject, month and averages are kept.
    expect(list.first.toString().contains('Titok'), isFalse);
  });

  test('classByMonth finds by id, then by name', () {
    final list = DktMonthlyAverage.listFromResponse({
      'data': [_row(9, 3.67), _row(10, 4.1)]
    });
    expect(DktMonthlyAverage.classByMonth(list, '403177', 'x'),
        {9: 3.67, 10: 4.1});
    expect(DktMonthlyAverage.classByMonth(list, '', 'magyar nyelv és irodalom'),
        {9: 3.67, 10: 4.1});
    expect(DktMonthlyAverage.classByMonth(list, '1', 'Fizika'), isEmpty);
  });

  test('classAvgAt uses the month, or the last earlier school month', () {
    final m = {9: 3.67, 10: 4.1, 12: 3.25};
    expect(GradeGraph.classAvgAt(m, DateTime(2026, 10, 5)), 4.1);
    // November missing → October
    expect(GradeGraph.classAvgAt(m, DateTime(2026, 11, 20)), 4.1);
    // January is after December in the school year
    expect(GradeGraph.classAvgAt(m, DateTime(2027, 1, 10)), 3.25);
    // Before September: nothing
    expect(GradeGraph.classAvgAt({10: 4.1}, DateTime(2026, 9, 3)), isNull);
    expect(GradeGraph.classAvgAt({}, DateTime(2026, 9, 3)), isNull);
  });
}
