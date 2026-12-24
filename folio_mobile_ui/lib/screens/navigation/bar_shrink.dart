import 'package:flutter/widgets.dart';

/// Whether the bottom menu bar is shrunk: scrolling a page down shrinks it,
/// scrolling up or reaching the top restores it.
class BarShrink extends ValueNotifier<bool> {
  BarShrink() : super(false);

  double _run = 0; // distance scrolled in the current direction

  bool onScroll(ScrollUpdateNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    // Only the finger counts: after a fling the momentum and the bounce at
    // the ends made the bar grow and shrink again while slowing down.
    if (n.dragDetails == null) return false;
    if (n.metrics.pixels > n.metrics.maxScrollExtent) return false;
    final d = n.scrollDelta ?? 0;
    if (n.metrics.pixels <= 40) {
      // Moving down: a page with a header (home) scrolls the header first,
      // then its list from 0. That is not the top of the page; restoring the
      // bar here made it shrink and grow back at the start of a flick.
      if (d > 0) return false;
      _run = 0;
      value = false;
      return false;
    }
    // a direction change starts a new run
    if ((d > 0) != (_run > 0)) _run = 0;
    _run += d;
    if (_run > 24) value = true;
    if (_run < -24) value = false;
    return false;
  }
}
