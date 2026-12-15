import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/models/settings.dart';
import 'package:folio_mobile_ui/screens/onboarding/live_tour.dart';
import 'package:provider/provider.dart';

Widget _card(SettingsProvider s, int i,
        {VoidCallback? onNext, VoidCallback? onClose}) =>
    ChangeNotifierProvider<SettingsProvider>.value(
      value: s,
      child: MaterialApp(
        home: Scaffold(
          body: LiveTourCard(
              index: i,
              onNext: onNext ?? () {},
              onBack: () {},
              onClose: onClose ?? () {}),
        ),
      ),
    );

void main() {
  tearDown(LiveTour.stop);

  test('new installs get the tour; markSeen removes it', () {
    final s = SettingsProvider.defaultSettings();
    expect(s.unseenNewFeatures, contains(onboardingFeatureKey));
    LiveTour.markSeen(s);
    expect(s.unseenNewFeatures, isNot(contains(onboardingFeatureKey)));
  });

  test('start / stop', () {
    LiveTour.start(demo: true);
    expect(LiveTour.step.value, 0);
    expect(LiveTour.demo, isTrue);
    LiveTour.stop();
    expect(LiveTour.step.value, isNull);
  });

  testWidgets('first step: Next and the close button', (tester) async {
    var next = 0, closed = 0;
    await tester.pumpWidget(_card(SettingsProvider.defaultSettings(), 0,
        onNext: () => next++, onClose: () => closed++));
    expect(
        find.byWidgetPredicate((w) =>
            w is Semantics &&
            w.properties.label == '1 / ${LiveTour.steps.length}'),
        findsOneWidget);
    await tester.tap(find.text('Next'));
    expect(next, 1);
    await tester.tap(find.byIcon(Icons.close_rounded));
    expect(closed, 1);
  });

  testWidgets('scholarship step has the switch', (tester) async {
    final s = SettingsProvider.defaultSettings();
    final i = LiveTour.steps.indexWhere((x) => x.scholarship);
    await tester.pumpWidget(_card(s, i));
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(s.showScholarship, isTrue);
  });

  testWidgets('last step: demo says Log in and closes', (tester) async {
    LiveTour.demo = true;
    var closed = 0;
    await tester.pumpWidget(_card(SettingsProvider.defaultSettings(),
        LiveTour.steps.length - 1,
        onClose: () => closed++));
    await tester.tap(find.text('Log in'));
    expect(closed, 1);
  });
}
