import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

const _blobAsset = 'assets/icons/ic_splash.png';

/// Small ink blot that "breathes" while data is refreshing.
class InkPulse extends StatefulWidget {
  const InkPulse({super.key, this.size = 34, this.color});

  final double size;
  final Color? color;

  @override
  State<InkPulse> createState() => _InkPulseState();
}

class _InkPulseState extends State<InkPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = CurvedAnimation(parent: _c, curve: Curves.easeInOut);
    return AnimatedBuilder(
      animation: t,
      builder: (context, _) => Opacity(
        opacity: 0.55 + 0.45 * t.value,
        child: Transform.scale(
          scale: 0.85 + 0.2 * t.value,
          child: Image.asset(_blobAsset,
              width: widget.size,
              height: widget.size,
              color: widget.color ?? Theme.of(context).colorScheme.secondary,
              colorBlendMode: BlendMode.srcIn),
        ),
      ),
    );
  }
}

/// Tinta's pull-to-refresh, the same on every page: the ink blot follows
/// the finger down from the top, then "breathes" while refreshing. The
/// list behind stays visible and scrollable.
class TintaRefresh extends StatefulWidget {
  const TintaRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.color,
    this.top = 8.0,
  });

  final Future<void> Function() onRefresh;
  final Widget child;

  /// Blot color; defaults to the theme accent.
  final Color? color;

  /// Where the blot rests while refreshing, from the top of the list.
  final double top;

  @override
  State<TintaRefresh> createState() => _TintaRefreshState();
}

class _TintaRefreshState extends State<TintaRefresh> {
  static const _pullRange = 110.0;
  final ValueNotifier<double> _pull = ValueNotifier(0);
  bool _refreshing = false;
  double _overscroll = 0;

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth != 0 || _refreshing) return false;
    if (n is OverscrollNotification && n.overscroll < 0 && n.dragDetails != null) {
      // Clamping physics (Android): overscroll comes as notifications.
      _overscroll -= n.overscroll;
    } else if (n is ScrollUpdateNotification) {
      if (n.metrics.pixels < 0) {
        // Bouncing physics: the list itself moves below its top.
        _overscroll = -n.metrics.pixels;
      } else if (n.dragDetails != null && _overscroll > 0) {
        _overscroll = (_overscroll - (n.scrollDelta ?? 0)).clamp(0, 1e9);
      } else if (n.metrics.pixels > 0) {
        _overscroll = 0;
      }
    } else if (n is ScrollEndNotification) {
      _overscroll = 0;
    }
    _pull.value = (_overscroll / _pullRange).clamp(0.0, 1.0);
    return false;
  }

  Future<void> _refresh() async {
    HapticFeedback.lightImpact();
    setState(() => _refreshing = true);
    try {
      // A fast refresh would only flash the blot; keep it a moment.
      await Future.wait([
        widget.onRefresh(),
        Future<void>.delayed(const Duration(milliseconds: 700)),
      ]);
    } finally {
      _overscroll = 0;
      _pull.value = 0;
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? Theme.of(context).colorScheme.secondary;
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScroll,
          child: RefreshIndicator.noSpinner(
            onRefresh: _refresh,
            // While refreshing the list makes room, so the blot never
            // covers the first item.
            child: AnimatedPadding(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.only(
                  top: _refreshing ? widget.top + 34 + 8 : 0),
              child: widget.child,
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: _refreshing
                  ? Padding(
                      padding: EdgeInsets.only(top: widget.top),
                      child: _InkBlotPulse(color: color),
                    )
                  : ValueListenableBuilder<double>(
                      valueListenable: _pull,
                      builder: (context, p, _) {
                        if (p <= 0) return const SizedBox.shrink();
                        final eased = Curves.easeOut.transform(p);
                        return Transform.translate(
                          offset: Offset(0, -34 + (34 + widget.top) * eased),
                          child: Opacity(
                            opacity: eased,
                            child: Transform.rotate(
                              angle: (1 - eased) * -0.6,
                              child: Transform.scale(
                                // A little "pop" once the pull is enough.
                                scale: p >= 1 ? 1.08 : 0.55 + 0.45 * eased,
                                child: _blot(color, 34),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }
}

Widget _blot(Color color, double size) => Image.asset(_blobAsset,
    width: size, height: size, color: color, colorBlendMode: BlendMode.srcIn);

class _InkBlotPulse extends StatelessWidget {
  const _InkBlotPulse({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 34,
        height: 34,
        child: InkPulse(color: color),
      );
}

/// Bounces at the top (pull-to-refresh needs it) but stops hard at the
/// bottom: repeated flicks could push a short list far up and leave an
/// empty background showing.
class TopBounceScrollPhysics extends BouncingScrollPhysics {
  const TopBounceScrollPhysics({super.parent});

  @override
  TopBounceScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      TopBounceScrollPhysics(parent: buildParent(ancestor));

  @override
  double applyBoundaryConditions(ScrollMetrics position, double value) {
    // past the end: refuse the overflow (like clamping physics)
    if (value > position.pixels &&
        position.pixels >= position.maxScrollExtent) {
      return value - position.pixels;
    }
    if (value > position.maxScrollExtent &&
        position.pixels < position.maxScrollExtent) {
      return value - position.maxScrollExtent;
    }
    return super.applyBoundaryConditions(position, value);
  }
}
