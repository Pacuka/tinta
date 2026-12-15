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

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    final top = position.minScrollExtent - maxTop;
    final bottom = position.maxScrollExtent + maxBottom;
    // already at / past a limit and moving further out: refuse it all
    if (value < position.pixels && position.pixels <= top) {
      return value - position.pixels;
    }
    if (value > position.pixels && position.pixels >= bottom) {
      return value - position.pixels;
    }
    // crossing a limit: allow up to it
    if (value < top && top < position.pixels) return value - top;
    if (value > bottom && position.pixels < bottom) {
      return value - math.max(bottom, position.pixels);
    }
    return super.applyBoundaryConditions(position, value);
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
