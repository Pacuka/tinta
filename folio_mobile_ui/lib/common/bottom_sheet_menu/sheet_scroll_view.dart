import 'package:folio/ui/tinta_scroll_physics.dart';
import 'package:flutter/material.dart';
import 'package:folio_mobile_ui/common/bottom_sheet_menu/rounded_bottom_sheet.dart';

/// Scrolling body of a bottom sheet. The scroll view takes the drag from the
/// sheet, so at the very top pulling down moves the whole sheet with the
/// finger (like a sheet without scrolling), and letting go far enough or
/// fast enough closes it.
class SheetScrollView extends StatefulWidget {
  const SheetScrollView({super.key, required this.child});

  final Widget child;

  /// How far (px) to pull past the top before the sheet closes, when the
  /// sheet itself can't be moved (not opened by showRoundedModalBottomSheet).
  static const closeDistance = 60.0;

  @override
  State<SheetScrollView> createState() => _SheetScrollViewState();
}

class _SheetScrollViewState extends State<SheetScrollView> {
  bool _closing = false;

  void _close() {
    _closing = true;
    Navigator.of(context).maybePop();
  }

  bool _onScroll(ScrollNotification n) {
    if (_closing || n.depth != 0) return false;
    final sheet = SheetDragScope.of(context);

    if (sheet == null) {
      // No handle on the sheet: close after a pull past the top.
      // No drag details: the bounce of a fling, not the finger.
      if (n is ScrollUpdateNotification &&
          n.dragDetails != null &&
          n.metrics.pixels < -SheetScrollView.closeDistance) {
        _close();
      }
      return false;
    }

    final height = context.size?.height ?? 600.0;
    if (n is OverscrollNotification &&
        n.dragDetails != null &&
        n.overscroll < 0) {
      // Pulled down at the top: the sheet follows the finger.
      sheet.value = (sheet.value + n.overscroll / height).clamp(0.0, 1.0);
    } else if (n is ScrollUpdateNotification &&
        n.dragDetails != null &&
        sheet.value < 1.0 &&
        (n.scrollDelta ?? 0) > 0) {
      // Pushed back up while the sheet is lowered: raise the sheet first,
      // keep the content at its top.
      sheet.value = (sheet.value + n.scrollDelta! / height).clamp(0.0, 1.0);
      Scrollable.maybeOf(n.context!)
          ?.position
          .correctPixels(n.metrics.minScrollExtent);
    } else if (n is ScrollEndNotification && sheet.value < 1.0) {
      final speed = n.dragDetails?.velocity.pixelsPerSecond.dy ?? 0.0;
      if (speed > 700.0 || sheet.value < 0.7) {
        _close();
      } else {
        sheet.forward();
      }
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final movesSheet = SheetDragScope.of(context) != null;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: SingleChildScrollView(
        physics: movesSheet
            ? const _NoTopBouncePhysics()
            : const TintaScrollPhysics(),
        child: widget.child,
      ),
    );
  }
}

/// Tinta's bounce, but not at the top: there the sheet moves instead.
class _NoTopBouncePhysics extends TintaScrollPhysics {
  const _NoTopBouncePhysics({super.parent});

  @override
  _NoTopBouncePhysics applyTo(ScrollPhysics? ancestor) =>
      _NoTopBouncePhysics(parent: buildParent(ancestor));

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    if (value < position.pixels &&
        position.pixels <= position.minScrollExtent) {
      return value - position.pixels; // at the top, pulled further down
    }
    if (value < position.minScrollExtent &&
        position.minScrollExtent < position.pixels) {
      return value - position.minScrollExtent; // reached the top
    }
    return super.applyBoundaryConditions(position, value);
  }
}
