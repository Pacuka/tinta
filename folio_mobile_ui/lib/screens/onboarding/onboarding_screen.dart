import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio_mobile_ui/common/tinta_switch.dart';
import 'package:provider/provider.dart';

import 'onboarding_screen.i18n.dart';

/// unseenNewFeatures key: new installs get it in the default settings.
const onboardingFeatureKey = 'onboarding';

class _Page {
  const _Page(this.icon, this.title, this.body, {this.scholarship = false});
  final IconData icon;
  final String title;
  final String body;
  final bool scholarship;
}

/// A short, skippable tour on first start (1.9): what Tinta can do, and the
/// scholarship estimate as an opt-in switch. Settings › Ismerkedés a
/// Tintával shows it again.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  /// Shows the tour and marks it seen when it closes (done or skipped).
  static Future<void> show(BuildContext context) async {
    await Navigator.of(context, rootNavigator: true).push(MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => const OnboardingScreen(),
    ));
    if (!context.mounted) return;
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    if (settings.unseenNewFeatures.contains(onboardingFeatureKey)) {
      settings.update(
          unseenNewFeatures: List<String>.from(settings.unseenNewFeatures)
            ..remove(onboardingFeatureKey));
    }
  }

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static final _pages = [
    _Page(Icons.waving_hand_rounded, "ob_welcome_title", "ob_welcome_body"),
    _Page(Icons.calendar_view_day_rounded, "ob_timetable_title",
        "ob_timetable_body"),
    _Page(Icons.show_chart_rounded, "ob_grades_title", "ob_grades_body"),
    _Page(Icons.savings_rounded, "ob_scholarship_title", "ob_scholarship_body",
        scholarship: true),
    _Page(Icons.palette_rounded, "ob_yours_title", "ob_yours_body"),
  ];

  bool get _last => _page == _pages.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_last) {
      Navigator.of(context).pop();
    } else {
      _controller.nextPage(
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final accent = Theme.of(context).colorScheme.secondary;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 4, right: 8),
                child: AnimatedOpacity(
                  opacity: _last ? 0 : 1,
                  duration: const Duration(milliseconds: 200),
                  child: TextButton(
                    onPressed: _last ? null : () => Navigator.of(context).pop(),
                    child: Text("ob_skip".obI18n,
                        style: TextStyle(
                            color: colors.text.withValues(alpha: .6),
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (context, i) => _PageView(page: _pages[i]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int i = 0; i < _pages.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page
                            ? accent
                            : colors.text.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor:
                        ThemeData.estimateBrightnessForColor(accent) ==
                                Brightness.dark
                            ? Colors.white
                            : Colors.black,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _next,
                  child: Text(
                    (_last ? "ob_start" : "ob_next").obI18n,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700),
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

class _PageView extends StatelessWidget {
  const _PageView({required this.page});
  final _Page page;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final accent = Theme.of(context).colorScheme.secondary;
    final settings = Provider.of<SettingsProvider>(context);

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 24),
              Container(
                width: 112,
                height: 112,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .14),
                  shape: BoxShape.circle,
                ),
                child: Icon(page.icon, size: 52, color: accent),
              ),
              const SizedBox(height: 36),
              Text(
                page.title.obI18n,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 28,
                  height: 1.15,
                  fontWeight: FontWeight.w800,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                page.body.obI18n,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  height: 1.45,
                  color: colors.text.withValues(alpha: .7),
                ),
              ),
              if (page.scholarship) ...[
                const SizedBox(height: 28),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.highlight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 8, 10, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text("ob_scholarship_switch".obI18n,
                              style: TextStyle(
                                  fontSize: 16,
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
                ),
                const SizedBox(height: 10),
                Text("ob_scholarship_later".obI18n,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 13,
                        color: colors.text.withValues(alpha: .5))),
              ],
              // Optical centre a bit above the middle.
              const SizedBox(height: 72),
            ],
          ),
        ),
      ),
    );
  }
}
