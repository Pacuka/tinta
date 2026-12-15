import 'package:flutter/material.dart';

/// For sheets whose whole body scrolls: the scroll view swallows the drag,
/// so the sheet could only be closed by tapping outside. Pulling down past
/// the top now closes it, like any other sheet.
class PullDownToClose extends StatefulWidget {
  const PullDownToClose({super.key, required this.child, this.distance = 70});

  final Widget child;
  final double distance;

  @override
  State<PullDownToClose> createState() => _PullDownToCloseState();
}

class _PullDownToCloseState extends State<PullDownToClose> {
  double _pulled = 0;
  bool _closed = false;

  bool _onScroll(ScrollNotification n) {
    if (_closed || n.depth != 0) return false;
    if (n is OverscrollNotification && n.overscroll < 0 && n.dragDetails != null) {
      _pulled -= n.overscroll; // clamping physics
    } else if (n is ScrollUpdateNotification && n.dragDetails != null) {
      _pulled = n.metrics.pixels < 0 ? -n.metrics.pixels : 0; // bouncing
    } else if (n is ScrollEndNotification) {
      _pulled = 0;
    }
    if (_pulled > widget.distance) {
      _closed = true;
      Navigator.of(context).maybePop();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollNotification>(
          onNotification: _onScroll, child: widget.child);
}
