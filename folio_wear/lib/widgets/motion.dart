import 'package:flutter/material.dart';

/// Animations for the watch. All of them respect the system "remove
/// animations" setting (MediaQuery.disableAnimations) and stay short:
/// a watch is glanced at for a second or two.

bool reduceMotion(BuildContext context) =>
    MediaQuery.maybeOf(context)?.disableAnimations ?? false;

/// Fades and slides a child up into place, [index] steps after the first one
/// (stagger for list items and stacked texts). Plays once, when first built.
class Entrance extends StatefulWidget {
  const Entrance({super.key, required this.child, this.index = 0, this.offset = 10.0});

  final Widget child;
  final int index;
  final double offset;

  static const step = Duration(milliseconds: 45);
  static const duration = Duration(milliseconds: 280);

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance> with SingleTickerProviderStateMixin {
  // only the first few items wait; later ones (scrolled into view) come at once
  late final Duration _wait = Entrance.step * widget.index.clamp(0, 6);
  late final AnimationController _c =
      AnimationController(vsync: this, duration: _wait + Entrance.duration);
  late final Animation<double> _t = CurvedAnimation(
    parent: _c,
    curve: Interval(_wait.inMilliseconds / (_wait + Entrance.duration).inMilliseconds, 1,
        curve: Curves.easeOutCubic),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.isDismissed && !_c.isAnimating) {
      if (reduceMotion(context)) {
        _c.value = 1;
      } else {
        _c.forward();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _t,
        child: widget.child,
        builder: (context, child) => Opacity(
          opacity: _t.value,
          child: Transform.translate(offset: Offset(0, (1 - _t.value) * widget.offset), child: child),
        ),
      );
}

/// Scales a child in with a small overshoot ("pops in"), e.g. a grade bubble.
class PopIn extends StatelessWidget {
  const PopIn({super.key, required this.child, this.delay = Duration.zero});

  final Widget child;
  final Duration delay;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return child;
    final total = delay + const Duration(milliseconds: 420);
    final start = delay.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: Curves.elasticOut),
      child: child,
      builder: (context, v, child) => Transform.scale(scale: 0.4 + 0.6 * v, child: child),
    );
  }
}

/// Switches content with a short cross-fade + slide when [switchKey] changes
/// (a new lesson starts, the break begins).
class ContentSwitcher extends StatelessWidget {
  const ContentSwitcher({super.key, required this.switchKey, required this.child});

  final Object switchKey;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
        duration: reduceMotion(context) ? Duration.zero : const Duration(milliseconds: 360),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        transitionBuilder: (child, a) => FadeTransition(
          opacity: a,
          child: SlideTransition(
            position: Tween(begin: const Offset(0, 0.06), end: Offset.zero).animate(a),
            child: child,
          ),
        ),
        child: KeyedSubtree(key: ValueKey(switchKey), child: child),
      );
}
