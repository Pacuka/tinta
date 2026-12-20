import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/ui/filter/list_motion.dart';

void main() {
  setUp(ListMotion.reset);

  testWidgets('calm from app start until the first sync has landed',
      (tester) async {
    await tester.pumpWidget(const SizedBox());
    expect(ListMotion.calm, isTrue);
    expect(ListMotion.duration, Duration.zero);

    ListMotion.syncStarted();
    ListMotion.syncEnded();
    // the last provider's rebuild may still be pending: stay calm 2 frames
    expect(ListMotion.calm, isTrue);
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(ListMotion.calm, isFalse);
    expect(ListMotion.duration, const Duration(milliseconds: 500));
  });

  testWidgets('a later sync is calm again, then animations come back',
      (tester) async {
    await tester.pumpWidget(const SizedBox());
    ListMotion.syncStarted();
    ListMotion.syncEnded();
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }
    expect(ListMotion.calm, isFalse);

    ListMotion.syncStarted();
    expect(ListMotion.calm, isTrue);
    ListMotion.syncEnded();
    for (var i = 0; i < 3; i++) {
      await tester.pump();
    }
    expect(ListMotion.calm, isFalse);
  });
}
