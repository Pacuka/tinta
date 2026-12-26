import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/rounding_limits.dart';
import 'package:folio/models/settings.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:folio_mobile_ui/screens/settings/rounding_screen.dart';
import 'package:i18n_extension/i18n_extension.dart';
import 'package:provider/provider.dart';

class _Grades extends ChangeNotifier implements GradeProvider {
  _Grades(this.own);

  final Map<String, RoundingLimits> own;

  @override
  List<Grade> get grades => [
        for (final (id, name) in [('m', 'Matematika'), ('t', 'Történelem')])
          Grade.fromJson({
            'Uid': id,
            'KeszitesDatuma': '2026-12-01T08:00:00Z',
            'Tantargy': {'Uid': id, 'Nev': name},
            'SzamErtek': 5,
            'SulySzazalekErtek': 100,
          }),
      ];

  @override
  RoundingLimits? customRoundingOf(String id) => own[id];

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

Future<SettingsProvider> _open(WidgetTester tester,
    {double textScale = 1.0,
    Map<String, RoundingLimits> own = const {}}) async {
  tester.view.physicalSize = const Size(360, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final settings = SettingsProvider.defaultSettings();
  await tester.pumpWidget(MultiProvider(
    providers: [
      ChangeNotifierProvider<SettingsProvider>.value(value: settings),
      ChangeNotifierProvider<GradeProvider>(create: (_) => _Grades(own)),
    ],
    child: MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: I18n(initialLocale: const Locale('hu', 'HU'), child: child!),
      ),
      home: const RoundingScreen(),
    ),
  ));
  await tester.pumpAndSettle();
  return settings;
}

final _save = find.widgetWithText(FilledButton, 'Mentés');

bool _enabled(WidgetTester t) => t.widget<FilledButton>(_save).enabled;

void main() {
  testWidgets('a beírt határ mentés után számít', (tester) async {
    final settings = await _open(tester);
    expect(_enabled(tester), isFalse);
    await tester.enterText(find.byKey(const ValueKey('limit5')), '4,67');
    await tester.pump();
    expect(settings.roundingLimits.mark(4.6), 5);
    await tester.tap(_save);
    await tester.pumpAndSettle();
    expect(settings.roundingLimits.mark(4.66), 4);
    expect(settings.roundingLimits.mark(4.67), 5);
    expect(settings.roundingLimits.mark(3.5), 4);
    expect(_enabled(tester), isFalse);
  });

  testWidgets('hibás számot nem lehet menteni', (tester) async {
    await _open(tester);
    for (final bad in ['', '3,9', '5,1', '4,,5']) {
      await tester.enterText(find.byKey(const ValueKey('limit5')), bad);
      await tester.pump();
      expect(find.text('4,01 és 5,00 közötti szám legyen'), findsOneWidget);
      expect(_enabled(tester), isFalse, reason: bad);
    }
  });

  testWidgets('az eltérő tantárgy látszik, nagy betűvel is', (tester) async {
    await _open(tester, textScale: 1.6, own: {
      't': RoundingLimits.of([150, 250, 350, 480])!
    });
    expect(find.text('5: 4,80, 4: 3,50, 3: 2,50, 2: 1,50'), findsOneWidget);
    expect(find.text('Az általános szerint'), findsOneWidget);
    // the different one comes first
    expect(tester.getTopLeft(find.text('Történelem')).dy,
        lessThan(tester.getTopLeft(find.text('Matematika')).dy));
  });
}
