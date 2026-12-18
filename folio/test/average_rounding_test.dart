import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/average_helper.dart';

void main() {
  group('roundAverage', () {
    test('0,51-es határ: 4,51 ötös, 4,50 még négyes', () {
      expect(AverageHelper.roundAverage(4.51, 0.51), 5);
      expect(AverageHelper.roundAverage(4.50, 0.51), 4);
    });

    test('0,7-es határ: 2,70 hármas, 2,69 kettes', () {
      expect(AverageHelper.roundAverage(2.70, 0.7), 3);
      expect(AverageHelper.roundAverage(2.69, 0.7), 2);
    });

    test('a megszokott 0,5: 3,5 négyes, 3,49 hármas', () {
      expect(AverageHelper.roundAverage(3.5, 0.5), 4);
      expect(AverageHelper.roundAverage(3.49, 0.5), 3);
    });

    test('egész átlag marad, ötösnél nem lesz több', () {
      expect(AverageHelper.roundAverage(5.0, 0.01), 5);
      expect(AverageHelper.roundAverage(3.0, 0.99), 3);
    });

    test('nincs jegy: 0; egy alatti átlag: egyes', () {
      expect(AverageHelper.roundAverage(0.0, 0.5), 0);
      expect(AverageHelper.roundAverage(0.4, 0.5), 1);
    });
  });

  group('roundingThreshold', () {
    test('a tárgy saját szabálya felülírja a globálisat', () {
      expect(AverageHelper.roundingThreshold(5.1, 5), closeTo(0.51, 1e-9));
      expect(AverageHelper.roundingThreshold(7.0, 5), closeTo(0.7, 1e-9));
    });

    test('egyéni szabály nélkül a globális (tizedekben) számít', () {
      expect(AverageHelper.roundingThreshold(null, 5), 0.5);
      expect(AverageHelper.roundingThreshold(null, 3), closeTo(0.3, 1e-9));
    });
  });

  group('parseCustomRounding', () {
    test('a régi szöveges formátum ("5.10") olvasható', () {
      expect(AverageHelper.parseCustomRounding('5.10'), 5.1);
      expect(AverageHelper.parseCustomRounding('8'), 8.0);
      expect(AverageHelper.parseCustomRounding(7.5), 7.5);
    });

    test('hiányzó vagy hibás érték: null, vagyis globális', () {
      expect(AverageHelper.parseCustomRounding(null), isNull);
      expect(AverageHelper.parseCustomRounding(''), isNull);
      expect(AverageHelper.parseCustomRounding('abc'), isNull);
      expect(AverageHelper.parseCustomRounding('NaN'), isNull);
      expect(AverageHelper.parseCustomRounding('0'), isNull);
      expect(AverageHelper.parseCustomRounding('10'), isNull);
      expect(AverageHelper.parseCustomRounding('-3'), isNull);
    });
  });
}
