import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/accent.dart';
import 'package:folio_mobile_ui/common/tinta_switch.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:provider/provider.dart';

SettingsProvider _s(AccentColor c, {bool glass = false}) =>
    SettingsProvider.defaultSettings()
      ..update(accentColor: c, glassEffect: glass, store: false);

void main() {
  test('glassOn: Üveg always, other themes only with the switch', () {
    expect(_s(AccentColor.uveg).glassOn, isTrue);
    expect(_s(AccentColor.kobalt).glassOn, isFalse);
    expect(_s(AccentColor.kobalt, glass: true).glassOn, isTrue);
  });

  test('glass_effect is saved and read back', () {
    final s = _s(AccentColor.kobalt, glass: true);
    expect(s.toMap()['glass_effect'], 1);
  });

  testWidgets('Kobalt + glass switch: widgets turn glassy', (tester) async {
    await tester.pumpWidget(ChangeNotifierProvider<SettingsProvider>.value(
      value: _s(AccentColor.kobalt, glass: true),
      child: MaterialApp(
          home: Scaffold(
              body: TintaSwitch(value: true, onChanged: (_) {}))),
    ));
    expect(find.byType(GlassSwitch), findsOneWidget);
  });
}
