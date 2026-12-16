import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/ui/tinta_scroll_physics.dart';

FixedScrollMetrics m(double pixels) => FixedScrollMetrics(
      minScrollExtent: 0,
      maxScrollExtent: 1000,
      pixels: pixels,
      viewportDimension: 800,
      axisDirection: AxisDirection.down,
      devicePixelRatio: 3,
    );

void main() {
  const p = TintaScrollPhysics();

  test('normal scrolling moves freely', () {
    expect(p.applyPhysicsToUserOffset(m(500), 30), 30);
    expect(p.applyPhysicsToUserOffset(m(500), -30), -30);
  });

  test('top: the finger cannot pull past the limit', () {
    // at the limit: pulling further does nothing
    expect(p.applyPhysicsToUserOffset(m(-200), 50), 0);
    // pushing back is always fine
    expect(p.applyPhysicsToUserOffset(m(-200), -50), lessThan(0));
    // near the limit: at most up to it
    expect(p.applyPhysicsToUserOffset(m(-199), 500), lessThanOrEqualTo(1.0));
  });

  test('bottom: the finger cannot pull past the limit', () {
    expect(p.applyPhysicsToUserOffset(m(1060), -50), 0);
    expect(p.applyPhysicsToUserOffset(m(1060), 50), greaterThan(0));
    expect(p.applyPhysicsToUserOffset(m(1059), -500),
        greaterThanOrEqualTo(-1.0));
  });

  test('the bounce-back is never blocked', () {
    expect(p.applyBoundaryConditions(m(-200), -230), 0);
    expect(p.applyBoundaryConditions(m(1060), 1090), 0);
  });

  Future<ScrollController> list(WidgetTester tester) async {
    final c = ScrollController();
    await tester.pumpWidget(MaterialApp(
      home: ListView.builder(
        controller: c,
        physics: const TintaScrollPhysics(
            parent: AlwaysScrollableScrollPhysics()),
        itemCount: 40,
        itemBuilder: (_, i) => SizedBox(height: 80, child: Text('$i')),
      ),
    ));
    return c;
  }

  testWidgets('a slow, long pull past the top springs back', (tester) async {
    final c = await list(tester);
    final g = await tester.startGesture(const Offset(200, 100));
    for (var i = 0; i < 40; i++) {
      await g.moveBy(const Offset(0, 40));
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(c.offset, greaterThanOrEqualTo(-TintaScrollPhysics.maxTop - 1));
    await g.up();
    await tester.pumpAndSettle();
    expect(c.offset, 0);
  });

  testWidgets('a hard pull past the end springs back', (tester) async {
    final c = await list(tester);
    c.jumpTo(c.position.maxScrollExtent);
    await tester.pump();
    await tester.fling(find.byType(ListView), const Offset(0, -900), 4000);
    await tester.pumpAndSettle();
    expect(c.offset, c.position.maxScrollExtent);
  });
}
