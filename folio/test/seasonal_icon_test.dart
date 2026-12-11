import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/seasonal_icon.dart';

void main() {
  String on(int y, int m, int d) => seasonalIconFor(DateTime(y, m, d, 15));

  test('húsvétvasárnap', () {
    expect(easterSunday(2027), DateTime(2027, 3, 28));
    expect(easterSunday(2026), DateTime(2026, 4, 5));
  });

  test('egynapos ünnepek nyernek', () {
    expect(on(2027, 3, 15), 'kokarda');
    expect(on(2027, 8, 20), 'froccs');
    expect(on(2027, 10, 23), 'froccs'); // a halloween-hét előtt
  });

  test('időszakok és határaik', () {
    expect(on(2026, 11, 30), kDefaultIcon);
    expect(on(2026, 12, 1), 'tel'); // tél december 1-jétől
    expect(on(2026, 12, 3), 'tel');
    expect(on(2026, 12, 4), 'karacsony'); // Mikulás-sapka dec. 4–6.
    expect(on(2026, 12, 6), 'karacsony');
    expect(on(2026, 12, 7), 'tel');
    expect(on(2026, 12, 23), 'tel');
    expect(on(2026, 12, 24), 'fenyo'); // karácsonyfa dec. 24–26.
    expect(on(2026, 12, 26), 'fenyo');
    expect(on(2026, 12, 27), 'tel');
    expect(on(2026, 12, 30), 'tel');
    expect(on(2026, 12, 31), 'szilveszter'); // újév dec. 31. – jan. 1.
    expect(on(2027, 1, 1), 'szilveszter');
    expect(on(2027, 1, 2), 'tel');
    expect(on(2027, 2, 14), 'valentin');
    expect(on(2027, 2, 28), 'tel');
    expect(on(2028, 2, 29), 'tel'); // szökőév
    expect(on(2027, 3, 1), kDefaultIcon);
    expect(on(2027, 3, 21), 'husvet'); // virágvasárnap
    expect(on(2027, 3, 29), 'husvet'); // húsvéthétfő
    expect(on(2027, 3, 30), kDefaultIcon);
    expect(on(2027, 10, 25), 'halloween');
    expect(on(2027, 10, 31), 'halloween');
  });

  test('ballagás: tartalék 2027-es dátumok', () {
    expect(on(2027, 4, 25), kDefaultIcon);
    expect(on(2027, 4, 26), 'ballagas');
    expect(on(2027, 5, 2), 'ballagas');
    expect(on(2027, 6, 14), 'ballagas');
    expect(on(2027, 6, 18), 'ballagas');
    expect(on(2027, 6, 19), kDefaultIcon);
  });

  test('ballagás: a saját iskola KRÉTA-dátumai felülírják', () {
    final spans = graduationSpans(
        seniorsLastDay: DateTime(2027, 5, 7),
        lastSchoolDay: DateTime(2027, 6, 16));
    String at(int m, int d) =>
        seasonalIconFor(DateTime(2027, m, d), graduation: spans);
    expect(at(4, 27), kDefaultIcon);
    expect(at(5, 3), 'ballagas');
    expect(at(5, 9), 'ballagas');
    expect(at(6, 14), 'ballagas');
    expect(at(6, 17), kDefaultIcon);
  });

  test('születésnap: minden ünnepet felülír, több fiók is lehet', () {
    final kids = [DateTime(2010, 12, 3), DateTime(2012, 3, 15)];
    expect(seasonalIconFor(DateTime(2026, 12, 3), birthdays: kids), 'szulinap');
    expect(seasonalIconFor(DateTime(2027, 3, 15), birthdays: kids), 'szulinap');
    expect(seasonalIconFor(DateTime(2026, 12, 4), birthdays: kids), 'karacsony');
  });

  test('születésnap: febr. 29. és hiányzó dátum', () {
    final leapling = [DateTime(2008, 2, 29)];
    expect(seasonalIconFor(DateTime(2027, 2, 28), birthdays: leapling), 'szulinap');
    expect(seasonalIconFor(DateTime(2028, 2, 28), birthdays: leapling), 'tel');
    expect(seasonalIconFor(DateTime(2028, 2, 29), birthdays: leapling), 'szulinap');
    expect(seasonalIconFor(DateTime(2026, 1, 1), birthdays: [DateTime(0)]),
        'szilveszter');
  });
}
