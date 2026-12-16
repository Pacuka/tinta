import 'dart:math' as math;

import 'package:flutter/material.dart';

/// iOS-style bounce with a limit. With plain bouncing physics, several quick
/// flicks in a row could push a list far past its end (top or bottom) and
/// leave an empty background showing. Here the list may overshoot a little,
/// enough for the natural bounce and the pull-to-refresh at the top, but no
/// further; on release it springs back as usual.
class TintaScrollPhysics extends BouncingScrollPhysics {
  const TintaScrollPhysics({super.parent});

  /// Room above the top: pull-to-refresh arms within this.
  static const double maxTop = 200.0;

  /// Room below the end: just a short bounce.
  static const double maxBottom = 60.0;

  @override
  TintaScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      TintaScrollPhysics(parent: buildParent(ancestor));

  // The limit applies only to the finger. Stopping the list at the limit
  // in applyBoundaryConditions also stopped the bounce-back animation
  // (a ballistic run ends as soon as a move is refused), and the list
  // stayed stuck past its end after a slow or hard pull.
  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final adjusted = super.applyPhysicsToUserOffset(position, offset);
    final top = position.minScrollExtent - maxTop;
    final bottom = position.maxScrollExtent + maxBottom;
    // the drag moves pixels by -adjusted
    if (adjusted > 0) {
      return math.max(0.0, math.min(adjusted, position.pixels - top));
    }
    if (adjusted < 0) {
      return math.min(0.0, math.max(adjusted, position.pixels - bottom));
    }
    return adjusted;
  }

  // Released past the end while still moving outwards: spring straight
  // back instead of first flying further out.
  @override
  Simulation? createBallisticSimulation(
      ScrollMetrics position, double velocity) {
    final outwards =
        (position.pixels < position.minScrollExtent && velocity < 0) ||
            (position.pixels > position.maxScrollExtent && velocity > 0);
    return super.createBallisticSimulation(position, outwards ? 0.0 : velocity);
  }
}

/// Uses [TintaScrollPhysics] wherever the platform would bounce (iOS),
/// for scrollables that don't set their own physics.
class TintaScrollBehavior extends MaterialScrollBehavior {
  const TintaScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    final base = super.getScrollPhysics(context);
    return base is BouncingScrollPhysics
        ? TintaScrollPhysics(parent: base.parent)
        : base;
  }
}
