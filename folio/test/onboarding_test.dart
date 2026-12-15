import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/models/settings.dart';
import 'package:folio_mobile_ui/screens/onboarding/onboarding_screen.dart';
import 'package:provider/provider.dart';

Widget _app(SettingsProvider s) => ChangeNotifierProvider<SettingsProvider>.value(
      value: s,
      child: MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => OnboardingScreen.show(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );

void main() {
  test('new installs get the tour', () {
    expect(SettingsProvider.defaultSettings().unseenNewFeatures,
        contains(onboardingFeatureKey));
  });

  testWidgets('skip closes the tour and marks it seen', (tester) async {
    final s = SettingsProvider.defaultSettings();
    await tester.pumpWidget(_app(s));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Tinta'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Tinta'), findsNothing);
    expect(s.unseenNewFeatures, isNot(contains(onboardingFeatureKey)));
  });

  testWidgets('scholarship switch on page 4, last page starts the app',
      (tester) async {
    final s = SettingsProvider.defaultSettings();
    expect(s.showScholarship, isFalse);
    await tester.pumpWidget(_app(s));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    for (int i = 0; i < 3; i++) {
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Show scholarship'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(s.showScholarship, isTrue);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Let's go"));
    await tester.pumpAndSettle();
    expect(find.text('open'), findsOneWidget);
  });
}
