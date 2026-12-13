import 'package:flutter_test/flutter_test.dart';
import 'package:folio/utils/format.dart';
import 'package:i18n_extension/i18n_extension.dart';

void main() {
  test('{név} becomes the first name', () {
    expect(localizeFill(welcomeToPattern("Hajrá, {név}!"), ["Botond"]),
        "Hajrá, Botond!");
  });

  test('a % sign stays a % sign', () {
    expect(localizeFill(welcomeToPattern("100% {név}"), ["Bo"]), "100% Bo");
  });

  test('round trip for the edit field', () {
    expect(welcomeFromPattern(welcomeToPattern("Szia {név} 50%")),
        "Szia {név} 50%");
  });

  test('{nev} without accent and {Név} work too', () {
    expect(localizeFill(welcomeToPattern("Szia {nev}"), ["Bo"]), "Szia Bo");
    expect(localizeFill(welcomeToPattern("Szia {Név}"), ["Bo"]), "Szia Bo");
  });

  test('{name} for English and German', () {
    expect(localizeFill(welcomeToPattern("Hi {name}"), ["Bo"]), "Hi Bo");
    expect(welcomeFromPattern("Hi %s", placeholder: "{name}"), "Hi {name}");
  });

  test('name twice does not crash', () {
    expect(fillWelcome(welcomeToPattern("Szia {név}, hajrá {név}!"), "Bo"),
        "Szia Bo, hajrá Bo!");
  });

  test('typed %s survives the edit round trip', () {
    expect(welcomeFromPattern(welcomeToPattern("5%s {név}")), "5%s {név}");
    expect(fillWelcome(welcomeToPattern("5%s {név}"), "Bo"), "5%s Bo");
  });
}
