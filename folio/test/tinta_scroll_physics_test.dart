import 'package:flutter/widgets.dart';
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

  test('normal scrolling and a small bounce are allowed', () {
    expect(p.applyBoundaryConditions(m(500), 600), 0);
    expect(p.applyBoundaryConditions(m(0), -50), 0);
    expect(p.applyBoundaryConditions(m(1000), 1040), 0);
  });

  test('top: stops at the limit, never further', () {
    // crossing the limit: only up to -200 is allowed
    expect(p.applyBoundaryConditions(m(-150), -260), -60);
    // already at the limit: nothing more
    expect(p.applyBoundaryConditions(m(-200), -230), -30);
    // moving back is always fine
    expect(p.applyBoundaryConditions(m(-200), -150), 0);
  });

  test('bottom: stops at the limit, never further', () {
    expect(p.applyBoundaryConditions(m(1040), 1100), 40);
    expect(p.applyBoundaryConditions(m(1060), 1090), 30);
    expect(p.applyBoundaryConditions(m(1060), 1000), 0);
  });
}
