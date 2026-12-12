import 'package:flutter_test/flutter_test.dart';
import 'package:folio_mobile_ui/pages/home/home_page.dart';
import 'package:folio_mobile_ui/pages/home/home_page.i18n.dart';

void main() {
  String pick(DateTime t, int seed,
          {bool parent = false, bool lessons = true}) =>
      pickGreeting(now: t, seed: seed, parent: parent, lessonsToday: lessons);

  test('same account, same day: same greeting all day', () {
    final a = pick(DateTime(2026, 12, 14, 7), 123);
    expect(pick(DateTime(2026, 12, 14, 7, 59), 123), a);
  });

  test('different accounts get different greetings', () {
    final t = DateTime(2026, 12, 14, 10);
    final seen = {for (var s = 0; s < 40; s++) pick(t, s * 7919)};
    expect(seen.length, greaterThan(5));
  });

  test('varies from day to day for one account', () {
    final seen = {
      for (var d = 1; d <= 20; d++) pick(DateTime(2027, 1, d, 10), 42)
    };
    expect(seen.length, greaterThan(4));
  });

  test('night: only night greetings, no jokes', () {
    for (var s = 0; s < 50; s++) {
      expect(["goodnight", "gn_1", "gn_2"],
          contains(pick(DateTime(2026, 12, 14, 23), s)));
    }
  });

  test('parents never get student jokes; no "no school" on a school Saturday',
      () {
    for (var s = 0; s < 200; s++) {
      expect(pick(DateTime(2026, 12, 14, 10), s, parent: true),
          isNot(startsWith("fun_")));
      expect(pick(DateTime(2026, 12, 12, 10), s, lessons: true),
          isNot(startsWith("gwe_")));
    }
  });

  test('every key has a Hungarian text with the name slot', () {
    for (var h in [2, 8, 14, 19]) {
      for (var d = 7; d <= 13; d++) {
        for (var s = 0; s < 60; s++) {
          for (final p in [true, false]) {
            final k = pick(DateTime(2026, 12, d, h), s, parent: p,
                lessons: d < 12);
            expect(k.i18n, contains("%s"), reason: k);
          }
        }
      }
    }
  });
}
