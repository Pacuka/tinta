import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio_mobile_ui/common/tinta_switch.dart';
import 'package:provider/provider.dart';

import 'onboarding_screen.i18n.dart';

/// unseenNewFeatures key: new installs get it in the default settings, and
/// the tour runs once on the first start (unless it ran in the demo).
const onboardingFeatureKey = 'onboarding';

class TourStep {
  const TourStep(this.page, this.title, this.body,
      {this.scholarship = false});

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
    TourStep("home", "tour_home_title", "tour_home_body"),
    TourStep("grades", "tour_grades_title", "tour_grades_body"),
    TourStep("grades", "ob_scholarship_title", "ob_scholarship_body",
        scholarship: true),
    TourStep("timetable", "tour_timetable_title", "tour_timetable_body"),
    TourStep("home", "tour_yours_title", "tour_yours_body"),
  ];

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

/// The floating card of one tour step.
class LiveTourCard extends StatelessWidget {
  const LiveTourCard({
    super.key,
    required this.index,
    required this.onNext,
    required this.onClose,
  });

  final int index;
  final VoidCallback onNext;

  /// Skip (×) or the last step's button.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final accent = Theme.of(context).colorScheme.secondary;
    final settings = Provider.of<SettingsProvider>(context);
    final s = LiveTour.steps[index];
    final last = index == LiveTour.steps.length - 1;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: Color.alphaBlend(
              accent.withValues(alpha: dark ? .10 : .06), colors.highlight),
          borderRadius: BorderRadius.circular(24),
          border: Border.fromBorderSide(glassHairline(context) == BorderSide.none
              ? BorderSide(color: accent.withValues(alpha: .25))
              : glassHairline(context)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: dark ? .45 : .14),
              blurRadius: 32,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        padding: const EdgeInsets.fromLTRB(18, 6, 8, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  "${index + 1} / ${LiveTour.steps.length}",
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: accent),
                ),
                const Spacer(),
                IconButton(
                  tooltip: "ob_skip".obI18n,
                  visualDensity: VisualDensity.compact,
                  onPressed: onClose,
                  icon: Icon(Icons.close_rounded,
                      size: 20, color: colors.text.withValues(alpha: .5)),
                ),
              ],
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Padding(
                key: ValueKey(index),
                padding: const EdgeInsets.only(right: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.title.obI18n,
                        style: TextStyle(
                            fontSize: 18,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            color: colors.text)),
                    const SizedBox(height: 6),
                    Text(s.body.obI18n,
                        style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: colors.text.withValues(alpha: .72))),
                    if (s.scholarship)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text("ob_scholarship_switch".obI18n,
                                  style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: colors.text)),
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
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor:
                        ThemeData.estimateBrightnessForColor(accent) ==
                                Brightness.dark
                            ? Colors.white
                            : Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    minimumSize: const Size(0, 40),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    last ? onClose() : onNext();
                  },
                  child: Text(
                    (last
                            ? (LiveTour.demo ? "tour_login" : "ob_start")
                            : "ob_next")
                        .obI18n,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
