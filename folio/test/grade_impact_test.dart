import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/grade_insights.dart';
import 'package:folio_kreta_api/models/grade.dart';

Grade _g(String id, int value, DateTime date,
        {int weight = 100,
        String type = 'evkozi_jegy_ertekeles',
        DateTime? written}) =>
    Grade.fromJson({
      "Uid": id,
      "KeszitesDatuma": date.toIso8601String(),
      "RogzitesDatuma": (written ?? date).toIso8601String(),
      "SzamErtek": value,
      "SzovegesErtek": "x",
      "SulySzazalekErteke": weight,
      "Tipus": {"Nev": type},
    });

final _d1 = DateTime(2026, 9, 10), _d2 = DateTime(2026, 9, 20);

void main() {
  group('gradeImpacts', () {
    test('first grade has no impact', () {
      final m = gradeImpacts([_g('a', 5, _d1)]);
      expect(m.containsKey('a'), isFalse);
    });

    test('5 then 3 → −1,00 (5,00 → 4,00)', () {
      final m = gradeImpacts([_g('b', 3, _d2), _g('a', 5, _d1)]);
      expect(m['b']!.before, 5.0);
      expect(m['b']!.after, 4.0);
      expect(m['b']!.delta, closeTo(-1.0, 1e-9));
    });

    test('weights count', () {
      final m = gradeImpacts([_g('a', 4, _d1), _g('b', 5, _d2, weight: 200)]);
      expect(m['b']!.delta, closeTo((4 + 10) / 3 - 4, 1e-9));
    });

    test('weight-0 and half-year grades are skipped', () {
      final m = gradeImpacts([
        _g('a', 4, _d1),
        _g('z', 5, _d2, weight: 0),
        _g('h', 5, _d2, type: 'felevi_jegy_ertekeles'),
      ]);
      expect(m.containsKey('z'), isFalse);
      expect(m.containsKey('h'), isFalse);
    });

    test('same day ordered by write date', () {
      final m = gradeImpacts([
        _g('late', 1, _d1, written: DateTime(2026, 9, 10, 14)),
        _g('early', 5, _d1, written: DateTime(2026, 9, 10, 9)),
      ]);
      expect(m.containsKey('early'), isFalse);
      expect(m['late']!.delta, closeTo(-2.0, 1e-9));
    });
  });

  group('formatImpact', () {
    test('signs and rounding', () {
      expect(formatImpact(0.2149), '+0,21');
      expect(formatImpact(-0.15), '−0,15');
      expect(formatImpact(0.004), '±0,00');
      expect(formatImpact(-0.004), '±0,00');
    });
  });
}
