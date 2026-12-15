import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/theme_code.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/accent.dart';

const _grades = [
  Color(0xFFFF0000),
  Color(0xFFFF8800),
  Color(0xFFFFFF00),
  Color(0xFF88FF00),
  Color(0xFF00FF00),
];

void main() {
  test('custom theme round trip', () {
    const t = ThemeCode(
      accent: AccentColor.custom,
      grades: _grades,
      background: Color(0xFF101820),
      highlight: Color(0xFF202830),
      accentColor: Color(0xFFFFB000),
      text: Color(0xFFEEEEEE),
      glass: true,
    );
    final code = t.encode();
    expect(code.startsWith(themeCodePrefix), isTrue);
    final back = ThemeCode.tryParse('Nézd ezt: $code jó, mi?')!;
    expect(back.accent, AccentColor.custom);
    expect(back.background, const Color(0xFF101820));
    expect(back.accentColor, const Color(0xFFFFB000));
    expect(back.icon, isNull);
    expect(back.grades, _grades);
    expect(back.glass, isTrue);
  });

  test('a built-in theme keeps only the name and grade colours', () {
    final code = const ThemeCode(
            accent: AccentColor.petrol,
            grades: _grades,
            background: Color(0xFF000000))
        .encode();
    final back = ThemeCode.tryParse(code)!;
    expect(back.accent, AccentColor.petrol);
    expect(back.background, isNull);
    expect(back.glass, isFalse);
  });

  test('broken or foreign codes give null', () {
    expect(ThemeCode.tryParse('hello'), isNull);
    expect(ThemeCode.tryParse('${themeCodePrefix}AAAA'), isNull);
    expect(ThemeCode.tryParse('${themeCodePrefix}!!!'), isNull);
  });

  test('apply puts the theme into the settings', () async {
    final s = SettingsProvider.defaultSettings();
    await const ThemeCode(
      accent: AccentColor.custom,
      grades: _grades,
      background: Color(0xFF101820),
      glass: true,
    ).apply(s);
    // update() stores by default; without a database that is a no-op.
    expect(s.accentColor, AccentColor.custom);
    expect(s.customBackgroundColor, const Color(0xFF101820));
    expect(s.gradeColors, _grades);
    expect(s.glassOn, isTrue);
  });
}
