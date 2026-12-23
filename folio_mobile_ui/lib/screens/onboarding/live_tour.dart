import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio_mobile_ui/common/tinta_switch.dart';
import 'package:provider/provider.dart';

import 'onboarding_screen.i18n.dart';

/// unseenNewFeatures key: new installs get it in the default settings, and
/// the tour runs once on the first start (unless it ran in the demo).
const onboardingFeatureKey = 'onboarding';

class TourStep {
  const TourStep(this.page, this.title, this.body,
      {this.scholarship = false,
      this.targets = const [],
      this.joinTargets = false});

  /// LiveTour.target ids to spotlight: the first one on screen, or with
  /// [joinTargets] all of them on screen together in one window.
  final List<String> targets;
  final bool joinTargets;

  /// Navbar page to show behind the card ("home", "grades", "timetable").
  final String page;
  final String title;
  final String body;
  final bool scholarship;
}

/// The live tour (1.9): a card floating above the navbar walks through the
/// real screens, switching pages as it goes. From the login screen it runs
/// on the demo account ("Nézd meg bejelentkezés nélkül"); on a first start
/// or from Settings it runs on the user's own data.
class LiveTour {
  LiveTour._();

  /// Index of the current step; null = no tour.
  static final step = ValueNotifier<int?>(null);

  /// The tour runs on the demo account: finishing it goes to the login.
  static bool demo = false;

  static const steps = [
    TourStep("home", "tour_home_title", "tour_home_body",
        targets: ["home_feed"]),
    TourStep("grades", "tour_grades_title", "tour_grades_body",
        targets: ["grades_avg"]),
    TourStep("grades", "ob_scholarship_title", "ob_scholarship_body",
        scholarship: true,
        targets: ["grades_avg", "scholarship"],
        joinTargets: true),
    TourStep("timetable", "tour_timetable_title", "tour_timetable_body",
        targets: ["timetable_menu"]),
    TourStep("home", "tour_yours_title", "tour_yours_body",
        targets: ["profile"]),
  ];

  /// The mounted targets per id, the newest last.
  static final Map<String, List<GlobalKey>> _targets = {};

  /// Marks [child] as a spotlight target of the tour (a plain wrapper
  /// otherwise).
  ///
  /// Each place has its own key. One shared key froze the app (ANR) when a
  /// second home page came up while the old one was still there (adding a
  /// user: the new page pushed over the old one): the key's subtree jumped
  /// between the two pages on every layout.
  static Widget target(String id, Widget child) =>
      _TourTarget(id: id, child: child);

  /// The newest mounted target for [id] (the page on top).
  static GlobalKey? targetKey(String id) {
    final keys = _targets[id];
    if (keys == null) return null;
    for (final k in keys.reversed) {
      if (k.currentContext != null) return k;
    }
    return null;
  }

  static void start({bool demo = false}) {
    LiveTour.demo = demo;
    step.value = 0;
  }

  static void stop() => step.value = null;

  /// Removes the first-start flag (the tour was seen, done or skipped).
  static void markSeen(SettingsProvider settings) {
    if (!settings.unseenNewFeatures.contains(onboardingFeatureKey)) return;
    settings.update(
        unseenNewFeatures: List<String>.from(settings.unseenNewFeatures)
          ..remove(onboardingFeatureKey));
  }
}

/// The floating card of one tour step. Follows the theme: the accent tints
/// the surface, the progress dots and the button.
class LiveTourCard extends StatefulWidget {
  const LiveTourCard({
    super.key,
    required this.index,
    required this.onNext,
    required this.onBack,
    required this.onClose,
  });

  final int index;
  final VoidCallback onNext;
  final VoidCallback onBack;

  /// Skip (×) or the last step's button.
  final VoidCallback onClose;

  @override
  State<LiveTourCard> createState() => _LiveTourCardState();
}

class _LiveTourCardState extends State<LiveTourCard> {
  static const _radius = 26.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppColors.of(context);
    final accent = theme.colorScheme.secondary;
    final dark = theme.brightness == Brightness.dark;
    final base = theme.scaffoldBackgroundColor;
    final surface = Color.alphaBlend(
        accent.withValues(alpha: dark ? .16 : .09),
        Color.alphaBlend(
            (dark ? Colors.white : Colors.black)
                .withValues(alpha: dark ? .05 : .0),
            base));
    final onAccent =
        ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
            ? Colors.white
            : Colors.black;

    final i = widget.index;
    final s = LiveTour.steps[i];
    final last = i == LiveTour.steps.length - 1;

    Widget content = Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeOutCubic,
              layoutBuilder: (cur, prev) => Stack(
                  alignment: Alignment.topLeft,
                  children: [...prev, if (cur != null) cur]),
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(
                  position: Tween(begin: const Offset(.04, 0), end: Offset.zero)
                      .animate(a),
                  child: child,
                ),
              ),
              child: _StepBody(
                key: ValueKey(i),
                step: s,
                accent: accent,
                colors: colors,
                onClose: widget.onClose,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              const SizedBox(width: 2),
              _Dots(count: LiveTour.steps.length, index: i, accent: accent),
              const Spacer(),
              AnimatedOpacity(
                opacity: i > 0 ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: IgnorePointer(
                  ignoring: i == 0,
                  child: TextButton(
                    onPressed: widget.onBack,
                    style: TextButton.styleFrom(
                      foregroundColor: colors.text.withValues(alpha: .7),
                      minimumSize: const Size(44, 44),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text("tour_back".obI18n,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              _PressScale(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: onAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    minimumSize: const Size(0, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    last ? widget.onClose() : widget.onNext();
                  },
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: Row(
                      key: ValueKey(last),
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          (last
                                  ? (LiveTour.demo ? "tour_login" : "ob_start")
                                  : "ob_next")
                              .obI18n,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                            last
                                ? Icons.check_rounded
                                : Icons.arrow_forward_rounded,
                            size: 18),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
            ],
          ),
        ],
      ),
    );

    final shape = BorderRadius.circular(_radius);
    // A plain surface: the overlay behind it already blurs the page.
    final card = Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: shape,
        border: Border.fromBorderSide(BorderSide(
            color:
                (dark ? Colors.white : Colors.black).withValues(alpha: .06))),
      ),
      child: content,
    );

    // Entrance: rises 24 px and fades in once; step changes animate inside.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child:
            Transform.translate(offset: Offset(0, 24 * (1 - t)), child: child),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: shape,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: dark ? .35 : .08),
                blurRadius: 6,
                offset: const Offset(0, 2)),
            BoxShadow(
                color: Colors.black.withValues(alpha: dark ? .40 : .12),
                blurRadius: 36,
                offset: const Offset(0, 14)),
          ],
        ),
        child: Material(color: Colors.transparent, child: card),
      ),
    );
  }
}

class _StepBody extends StatelessWidget {
  const _StepBody({
    super.key,
    required this.step,
    required this.accent,
    required this.colors,
    required this.onClose,
  });

  final TourStep step;
  final Color accent;
  final ThemeAppColors colors;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final Color text = colors.text;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(step.title.obI18n,
                  style: TextStyle(
                      fontSize: 18,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: text)),
            ),
            IconButton(
              tooltip: "ob_skip".obI18n,
              onPressed: onClose,
              icon: Icon(Icons.close_rounded,
                  size: 20, color: text.withValues(alpha: .5)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Text(step.body.obI18n,
              style: TextStyle(
                  fontSize: 14.5,
                  height: 1.42,
                  color: text.withValues(alpha: .74))),
        ),
        if (step.scholarship)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              HapticFeedback.selectionClick();
              settings.update(showScholarship: !settings.showScholarship);
            },
            child: Container(
              margin: const EdgeInsets.only(top: 10, right: 8),
              padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text("ob_scholarship_switch".obI18n,
                        style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: text)),
                  ),
                  TintaSwitch(
                    value: settings.showScholarship,
                    onChanged: (v) {
                      HapticFeedback.selectionClick();
                      settings.update(showScholarship: v);
                    },
                    activeColor: accent,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Progress: the current step is a stretched pill, done steps are solid.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.index, required this.accent});

  final int count;
  final int index;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: "${index + 1} / $count",
      child: Row(
        children: [
          for (var k = 0; k < count; k++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              margin: const EdgeInsets.only(right: 5),
              width: k == index ? 20 : 7,
              height: 7,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: k <= index ? 1 : .25),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}

/// Scales to 0.96 while pressed.
class _PressScale extends StatefulWidget {
  const _PressScale({required this.child});
  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => setState(() => _down = true),
      onPointerUp: (_) => setState(() => _down = false),
      onPointerCancel: (_) => setState(() => _down = false),
      child: AnimatedScale(
        scale: _down ? .96 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// The whole tour layer: the screen is blurred and dimmed except a rounded
/// window over the step's target, and the card sits next to that window
/// (below it when there is room, otherwise above). Both glide to the next
/// target when the step changes.
class LiveTourOverlay extends StatefulWidget {
  const LiveTourOverlay({
    super.key,
    required this.index,
    required this.onNext,
    required this.onBack,
    required this.onClose,
  });

  final int index;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onClose;

  @override
  State<LiveTourOverlay> createState() => _LiveTourOverlayState();
}

class _LiveTourOverlayState extends State<LiveTourOverlay> {
  final _rootKey = GlobalKey();
  final _cardKey = GlobalKey();
  Rect? _hole;
  double _cardH = 240;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _scheduleMeasure();
  }

  @override
  void didUpdateWidget(LiveTourOverlay old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) _scheduleMeasure();
  }

  /// The page under the overlay may still be switching or loading, so the
  /// target is measured a few times after a step change.
  void _scheduleMeasure() {
    final gen = ++_gen;
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure(gen));
    for (final ms in [150, 400, 800]) {
      Future.delayed(Duration(milliseconds: ms), () => _measure(gen));
    }
  }

  void _measure(int gen) {
    if (!mounted || gen != _gen) return;
    final root = _rootKey.currentContext?.findRenderObject() as RenderBox?;
    if (root == null || !root.hasSize) return;
    final step = LiveTour.steps[widget.index];
    Rect? found, last;
    for (final id in step.targets) {
      final box = LiveTour.targetKey(id)?.currentContext?.findRenderObject()
          as RenderBox?;
      if (box == null || !box.attached || !box.hasSize) continue;
      final r = root.globalToLocal(box.localToGlobal(Offset.zero)) & box.size;
      final screen = Offset.zero & root.size;
      if (r.isEmpty || !screen.overlaps(r)) continue;
      final pad = r.shortestSide < 64 ? 6.0 : 8.0;
      final hit = r.inflate(pad).intersect(screen.deflate(4));
      if (!step.joinTargets) {
        found = hit;
        break;
      }
      found = found == null ? hit : found.expandToInclude(hit);
      last = hit;
    }
    final cardBox = _cardKey.currentContext?.findRenderObject() as RenderBox?;
    final cardH = cardBox?.hasSize == true ? cardBox!.size.height : _cardH;

    // A joined window too tall to fit beside the card (the scholarship card
    // opened under the average): keep only the last target, the new one.
    if (step.joinTargets && last != null && found != null) {
      final mq = MediaQuery.of(context);
      final top = mq.padding.top + 12;
      final bottom = root.size.height - mq.padding.bottom - 96;
      final fits =
          found.bottom + 14 + cardH <= bottom || found.top - 14 - cardH >= top;
      if (!fits) found = last;
    }

    if (found != _hole || cardH != _cardH) {
      setState(() {
        _hole = found;
        _cardH = cardH;
      });
    }
  }

  bool? _scholarship;

  @override
  Widget build(BuildContext context) {
    final scholarship =
        context.select<SettingsProvider, bool>((s) => s.showScholarship);
    if (_scholarship != null && _scholarship != scholarship) {
      _scheduleMeasure();
    }
    _scholarship = scholarship;
    final mq = MediaQuery.of(context);
    final rootBox = _rootKey.currentContext?.findRenderObject() as RenderBox?;
    final size = rootBox?.hasSize == true ? rootBox!.size : mq.size;
    // tablet: a card, not a banner across the screen
    final side = size.width > 600 ? (size.width - 560) / 2 : 14.0;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Reduced motion: jump instead of gliding.
    final glide = Duration(milliseconds: mq.disableAnimations ? 0 : 420);

    // Re-measure the card after this frame (its height changes per step).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final b = _cardKey.currentContext?.findRenderObject() as RenderBox?;
      if (mounted && b != null && b.hasSize && b.size.height != _cardH) {
        setState(() => _cardH = b.size.height);
      }
    });

    final hole = _hole;
    final minTop = mq.padding.top + 12;
    // Keep the card clear of the navbar at the bottom.
    final bottomLimit = size.height - mq.padding.bottom - 96;
    final maxTop = bottomLimit - _cardH;
    double top;
    if (hole == null) {
      top = (size.height - _cardH) / 2;
    } else {
      final below = hole.bottom + 14;
      final above = hole.top - 14 - _cardH;
      if (below <= maxTop) {
        top = below;
      } else if (above >= minTop) {
        top = above;
      } else {
        // Neither fits whole: the side with more room.
        top =
            (bottomLimit - hole.bottom) >= (hole.top - minTop) ? below : above;
      }
    }
    top = top.clamp(minTop, maxTop < minTop ? minTop : maxTop);

    final holeRect = hole ??
        Rect.fromCenter(
            center: Offset(size.width / 2, top + _cardH / 2),
            width: 0,
            height: 0);

    return SizedBox.expand(
      key: _rootKey,
      child: Stack(
        children: [
          // Blur + dim with a window; taps on the page are held back.
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: TweenAnimationBuilder<Rect?>(
                tween: RectTween(end: holeRect),
                duration: glide,
                curve: Curves.easeOutCubic,
                builder: (context, r, _) {
                  final rect = r ?? holeRect;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: ClipPath(
                          clipper: _HoleClipper(rect, 22),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                            child: ColoredBox(
                                color: Colors.black
                                    .withValues(alpha: dark ? .40 : .30)),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          AnimatedPositioned(
            duration: glide,
            curve: Curves.easeOutCubic,
            left: side,
            right: side,
            top: top,
            child: LiveTourCard(
              key: _cardKey,
              index: widget.index,
              onNext: widget.onNext,
              onBack: widget.onBack,
              onClose: widget.onClose,
            ),
          ),
        ],
      ),
    );
  }
}

class _HoleClipper extends CustomClipper<Path> {
  _HoleClipper(this.hole, this.radius);
  final Rect hole;
  final double radius;

  @override
  Path getClip(Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    if (hole.width > 1) {
      path.addRRect(RRect.fromRectAndRadius(hole, Radius.circular(radius)));
    }
    return path;
  }

  @override
  bool shouldReclip(_HoleClipper old) =>
      old.hole != hole || old.radius != radius;
}


class _TourTarget extends StatefulWidget {
  const _TourTarget({required this.id, required this.child});

  final String id;
  final Widget child;

  @override
  State<_TourTarget> createState() => _TourTargetState();
}

class _TourTargetState extends State<_TourTarget> {
  final _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    (LiveTour._targets[widget.id] ??= []).add(_key);
  }

  @override
  void didUpdateWidget(_TourTarget old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) {
      LiveTour._targets[old.id]?.remove(_key);
      (LiveTour._targets[widget.id] ??= []).add(_key);
    }
  }

  @override
  void dispose() {
    LiveTour._targets[widget.id]?.remove(_key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KeyedSubtree(key: _key, child: widget.child);
}
