import 'package:folio/ui/tinta_scroll_physics.dart';
import 'package:folio/utils/presentation.dart';

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio_mobile_ui/screens/onboarding/live_tour.dart';
import 'package:folio_mobile_ui/common/ink_motion.dart';
import 'package:folio_mobile_ui/common/ink_stroke.dart';
import 'package:folio_mobile_ui/screens/navigation/large_layout.dart';
import 'package:folio/helpers/average_helper.dart';
import 'package:folio/helpers/grade_insights.dart';
import 'package:folio/helpers/motion_once.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/ui/widgets/grade/grade_tile.dart';
import 'package:folio/utils/format.dart';
import 'package:folio_kreta_api/models/dkt_subject_average.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/models/group_average.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:folio_mobile_ui/common/average_display.dart';
import 'package:folio_mobile_ui/common/bottom_sheet_menu/rounded_bottom_sheet.dart';
import 'package:folio_mobile_ui/common/haptic.dart';
import 'package:folio_mobile_ui/common/panel/panel.dart';
import 'package:folio_mobile_ui/common/trend_display.dart';
import 'package:folio_mobile_ui/common/widgets/cretification/certification_tile.dart';
import 'package:folio_mobile_ui/common/widgets/grade/grade_subject_tile.dart';
import 'package:folio_mobile_ui/common/widgets/grade/grade_viewable.dart';
import 'package:folio_mobile_ui/pages/grades/calculator/grade_calculator.dart';
import 'package:folio_mobile_ui/pages/grades/fail_warning.dart';
import 'package:folio_mobile_ui/pages/grades/grade_distribution.dart';
import 'package:folio_mobile_ui/pages/grades/goal_planner/goal_button.dart';
import 'package:folio_mobile_ui/pages/grades/calculator/grade_calculator_provider.dart';
import 'package:folio_mobile_ui/pages/grades/average_sparkline.dart';
import 'package:folio_mobile_ui/pages/grades/graph.dart';
import 'package:folio_mobile_ui/pages/grades/subject_grades_container.dart';
import 'package:folio_mobile_ui/screens/navigation/navigation_route_handler.dart';
import 'package:folio_mobile_ui/screens/navigation/navigation_screen.dart';
import 'package:folio_mobile_ui/screens/settings/settings_helper.dart';
import 'package:provider/provider.dart';

import 'grades_page.i18n.dart';

import 'package:i18n_extension/i18n_extension.dart' show I18n;

import 'scholarship_card.dart';

class GradesPage extends StatefulWidget {
  const GradesPage({super.key});

  static void jump(BuildContext context) {
    NavigationScreen.of(context)
        ?.customRoute(navigationPageRoute((context) => const GradesPage()));
    NavigationScreen.of(context)?.setPage("grades");
  }

  @override
  State<GradesPage> createState() => _GradesPageState();
}

class _GradesPageState extends State<GradesPage> with TickerProviderStateMixin {
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  late TabController _tabController;
  // tablet: subjects and the chosen one side by side, no tabs (set in build)
  bool _split = false;
  // Gentle "no" shake when the Jegyek tab is tapped with no subject.
  late AnimationController _shake;

  int _periodDays = 0;
  GradeSubject? _selectedSubject;
  double _selectedGroupAvg = 0.0;
  PersistentBottomSheetController? _sheetController;

  static const _periods = [0, 90, 30, 14, 7];
  static const _periodKeys = [
    'annual_average',
    '3_months_average',
    '30_days_average',
    '14_days_average',
    '7_days_average',
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _shake = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    NavigationScreen.tabBackHandler = _handleBack;
  }

  @override
  void dispose() {
    if (NavigationScreen.tabBackHandler == _handleBack) {
      NavigationScreen.tabBackHandler = null;
    }
    _tabController.dispose();
    _shake.dispose();
    super.dispose();
  }

  Future<bool> _handleBack() async {
    if (!mounted) return false;
    // 1. Close calculator sheet if open
    if (_sheetController != null) {
      _sheetController!.close();
      return true;
    }
    // 2. Go back to subjects tab when on subject detail tab
    if (_tabController.index == 1) {
      _tabController.animateTo(0);
      return true;
    }
    // 3. Close modal route if on top of inner navigator
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
      return true;
    }
    return false;
  }

  List<Grade> _applyPeriod(List<Grade> grades) {
    if (_periodDays == 0) return grades;
    final cutoff = DateTime.now().subtract(Duration(days: _periodDays));
    return grades.where((g) => g.date.isAfter(cutoff)).toList();
  }

  void _openCalculator(BuildContext context) {
    final calcProvider = Provider.of<GradeCalculatorProvider>(
      context,
      listen: false,
    );
    final gradeProvider = Provider.of<GradeProvider>(context, listen: false);
    final settings = Provider.of<SettingsProvider>(context, listen: false);

    performHapticFeedback(settings.vibrate);
    calcProvider.clear();
    calcProvider.addAllGrades(gradeProvider.grades);

    final subject = _split || _tabController.index == 1
        ? _selectedSubject
        : null;

    _sheetController = _scaffoldKey.currentState?.showBottomSheet(
      (ctx) {
        final sidebar = useSidebar(ctx);
        final sheet = RoundedBottomSheet(
          // same radius as the route's own sheet shape, or the corners clip
          // the glass rim ("milyen a széle", 2026-11-29)
          borderRadius: 28.0,
          showHandle: false,
          noBarrier: true,
          // Keep the content above the floating navbar (none by the sidebar).
          child: Padding(
            padding: EdgeInsets.only(
              bottom: sidebar ? 0.0 : 96.0 + MediaQuery.of(ctx).padding.bottom,
            ),
            child: GradeCalculator(subject, aboveNavbar: !sidebar),
          ),
        );
        if (!useLargeLayout(ctx)) return sheet;
        // Two columns: over the chosen subject, the list stays usable.
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: useTwoColumns(ctx)
              ? [const Spacer(flex: 9), Expanded(flex: 11, child: sheet)]
              : [
                  Flexible(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: sheet,
                    ),
                  ),
                ],
        );
      },
      backgroundColor: const Color(0x00000000),
      constraints: useLargeLayout(context) ? const BoxConstraints() : null,
      elevation: useLargeLayout(context) ? 0.0 : 12.0,
    );

    _sheetController?.closed.then((_) {
      if (mounted) {
        calcProvider.clear();
        setState(() => _sheetController = null);
      }
    });
  }

  void _showPeriodModal(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    performHapticFeedback(settings.vibrate);
    showModalBottomSheet(
      context: context,
      backgroundColor:
          tintaSheetRouteColor(context) ??
          Theme.of(context).scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => tintaSheetBody(
        ctx,
        borderRadius: 20,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: _periods.asMap().entries.map((entry) {
                final isSelected = _periodDays == entry.value;
                return ListTile(
                  title: Text(
                    _periodKeys[entry.key].i18n,
                    style: TextStyle(
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                    ),
                  ),
                  trailing: isSelected
                      ? Icon(
                          Icons.check_rounded,
                          color: Theme.of(ctx).colorScheme.secondary,
                        )
                      : null,
                  onTap: () {
                    setState(() => _periodDays = entry.value);
                    Navigator.pop(ctx);
                  },
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  void _showStatsModal(
    BuildContext context,
    List<Grade> grades,
    double classAvg,
  ) {
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    performHapticFeedback(settings.vibrate);
    final total = gradeCounts(grades).fold(0, (a, b) => a + b);

    showModalBottomSheet(
      context: context,
      backgroundColor:
          tintaSheetRouteColor(context) ??
          Theme.of(context).scaffoldBackgroundColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => tintaSheetBody(
        ctx,
        borderRadius: 24,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'grades_cnt'.i18n.fill([total.toString()]),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (grades.length >= 2) ...[
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GradeGraph(grades, classAvg: classAvg),
                  ),
                ],
                const SizedBox(height: 16),
                GradeDistributionBars(grades: grades),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gradeProvider = Provider.of<GradeProvider>(context);
    final calcProvider = Provider.of<GradeCalculatorProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);

    final isCalcMode = calcProvider.ghosts.isNotEmpty;
    final rawGrades = isCalcMode ? calcProvider.grades : gradeProvider.grades;
    final allMidYear = rawGrades
        .where(
          (g) =>
              g.type == GradeType.midYear ||
              (isCalcMode && g.type == GradeType.ghost),
        )
        .toList();
    final filtered = _applyPeriod(allMidYear);

    final subjects =
        rawGrades
            .map(
              (g) => GradeSubject(
                id: g.subject.id,
                name: g.subject.name,
                category: g.subject.category,
                renamedTo: g.subject.renamedTo,
                customRounding: g.subject.customRounding,
                teacher: g.teacher,
              ),
            )
            .toSet()
            .where((s) => s.name != 'All')
            .toList()
          ..sort((a, b) => a.name.compareTo(b.name));

    final subjectAvgMap = <GradeSubject, double>{};
    for (final s in subjects) {
      final avg = AverageHelper.averageEvals(
        filtered.where((g) => g.subject == s).toList(),
      );
      if (avg > 0) subjectAvgMap[s] = avg;
    }

    final currentAvg = AverageHelper.averageEvals(filtered);
    final prevAvg = AverageHelper.averageEvals(
      allMidYear
          .where(
            (g) => g.date.isBefore(
              DateTime.now().subtract(const Duration(days: 30)),
            ),
          )
          .toList(),
    );

    // Official class averages; if the school hides them, the DKT ones.
    final classAvgs = gradeProvider.groupAverages.isNotEmpty
        ? gradeProvider.groupAverages.map((e) => e.average).toList()
        : gradeProvider.dktAverages
              .map((e) => e.classAverage)
              .whereType<double>()
              .toList();
    final totalClassAvg = classAvgs.isEmpty
        ? 0.0
        : classAvgs.fold(0.0, (a, b) => a + b) / classAvgs.length;

    final subjectAvg = subjectAvgMap.isEmpty
        ? 0.0
        : subjectAvgMap.entries
                  .map(
                    (e) => AverageHelper.roundAverage(
                      e.value,
                      AverageHelper.roundingThreshold(
                        e.key.customRounding,
                        settings.rounding,
                      ),
                    ),
                  )
                  .fold(0.0, (a, b) => a + b) /
              subjectAvgMap.length;

    final currentPeriodKey = _periodKeys[_periods.indexOf(_periodDays)];
    final colorScheme = Theme.of(context).colorScheme;
    _split = useTwoColumns(context);

    return Scaffold(
      key: _scaffoldKey,
      body: AnimatedBuilder(
        animation: _shake,
        builder: (context, child) => Transform.translate(
          // three small, fading swings
          offset: Offset(
            sin(_shake.value * pi * 6) * 5 * (1 - _shake.value),
            0,
          ),
          child: child,
        ),
        child: Column(
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(28.0),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(
                            20.0,
                            12.0,
                            20.0,
                            0.0,
                          ),
                          child: Row(
                            children: [
                              if (Navigator.of(context).canPop()) ...[
                                Transform.translate(
                                  // keeps the old position despite the bigger tap area
                                  offset: const Offset(-5.0, 0),
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () =>
                                        Navigator.of(context).maybePop(),
                                    child: Padding(
                                      // 44pt tap target (Apple HIG); the visible button stays 34pt
                                      padding: const EdgeInsets.all(5.0),
                                      child: Container(
                                        padding: const EdgeInsets.all(8.0),
                                        decoration: BoxDecoration(
                                          color: colorScheme.onPrimaryContainer
                                              .withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(
                                            12.0,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.arrow_back_ios_new_rounded,
                                          size: 18.0,
                                          color: colorScheme.onPrimaryContainer,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 2.0),
                              ],
                              Text(
                                'page_title_grades'.i18n,
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: colorScheme.onPrimaryContainer,
                                ),
                              ),
                              const Spacer(),
                              // Tantárgyak fülön: összátlag-kalkulátor (bármelyik
                              // tárgyba írhatsz kitalált jegyet), tárgynál: csak
                              // az adott tárgy.
                              // Célátlag: csak egy tárgy oldalán
                              if (_sheetController == null &&
                                  !isCalcMode &&
                                  (_split || _tabController.index == 1) &&
                                  _selectedSubject != null) ...[
                                Transform.translate(
                                  offset: const Offset(5.0, 0),
                                  child: GoalButton(
                                    subject: _selectedSubject!,
                                    color: colorScheme.onPrimaryContainer,
                                  ),
                                ),
                              ],
                              if (_sheetController == null && !isCalcMode)
                                Transform.translate(
                                  offset: const Offset(5.0, 0),
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () => _openCalculator(context),
                                    child: Padding(
                                      // 44pt tap target (Apple HIG); the visible button stays 34pt
                                      padding: const EdgeInsets.all(5.0),
                                      child: Container(
                                        padding: const EdgeInsets.all(8.0),
                                        decoration: BoxDecoration(
                                          color: colorScheme.onPrimaryContainer
                                              .withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(
                                            12.0,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.calculate_outlined,
                                          size: 18.0,
                                          color: colorScheme.onPrimaryContainer,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (!_split)
                          TabBar(
                            controller: _tabController,
                            onTap: (i) {
                              if (i == 1 && _selectedSubject == null) {
                                _tabController.index = 0;
                                HapticFeedback.mediumImpact();
                                _shake.forward(from: 0);
                              }
                            },
                            dividerColor: Colors.transparent,
                            labelColor: colorScheme.secondary,
                            unselectedLabelColor: colorScheme.onPrimaryContainer
                                .withValues(alpha: 0.65),
                            labelStyle: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                            unselectedLabelStyle: const TextStyle(
                              fontWeight: FontWeight.w500,
                              fontSize: 13.5,
                            ),
                            indicatorSize: TabBarIndicatorSize.tab,
                            indicatorPadding: const EdgeInsets.symmetric(
                              horizontal: 8.0,
                              vertical: 6.0,
                            ),
                            isScrollable: false,
                            indicator: BoxDecoration(
                              color: colorScheme.secondary.withValues(
                                alpha: isGlassTheme(context) ? 0.24 : 0.15,
                              ),
                              borderRadius: BorderRadius.circular(14.0),
                              border: isGlassTheme(context)
                                  ? Border.all(
                                      color: Colors.white.withValues(
                                        alpha: 0.12,
                                      ),
                                    )
                                  : null,
                            ),
                            overlayColor: WidgetStateProperty.all(
                              const Color(0x00000000),
                            ),
                            splashFactory: NoSplash.splashFactory,
                            padding: const EdgeInsets.fromLTRB(
                              12.0,
                              8.0,
                              12.0,
                              14.0,
                            ),
                            tabs: [
                              Tab(text: 'subjects_tab'.i18n),
                              // Before choosing a subject the tab is faded;
                              // after, it shows which subject is open.
                              Tab(
                                child: Opacity(
                                  opacity: _selectedSubject == null ? 0.45 : 1,
                                  child: Text(
                                    _selectedSubject == null
                                        ? 'grades_tab'.i18n
                                        : (_selectedSubject!.isRenamed &&
                                                      settings
                                                          .renamedSubjectsEnabled
                                                  ? _selectedSubject!.renamedTo
                                                  : null) ??
                                              _selectedSubject!.name.capital(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
                const InkStroke(style: InkStyle.still),
              ],
            ),
            Expanded(
              child: Builder(
                builder: (context) {
                  final subjectsTab = _SubjectsTab(
                    gradeProvider: gradeProvider,
                    settings: settings,
                    subjects: subjects,
                    subjectAvgMap: subjectAvgMap,
                    currentAvg: currentAvg,
                    prevAvg: prevAvg,
                    totalClassAvg: totalClassAvg,
                    subjectAvg: subjectAvg,
                    filteredGrades: filtered,
                    periodDays: _periodDays,
                    currentPeriodKey: currentPeriodKey,
                    onPeriodTap: () => _showPeriodModal(context),
                    onSubjectTap: (subject, groupAvg) {
                      setState(() {
                        _selectedSubject = subject;
                        _selectedGroupAvg = groupAvg;
                      });
                      if (!_split) _tabController.animateTo(1);
                    },
                    onShowStats: (grades) =>
                        _showStatsModal(context, grades, totalClassAvg),
                    // a kalkulátor lapja ne takarja el a lista alját
                    bottomExtra:
                        _sheetController != null && !_split ? 269.0 : 0.0,
                  );
                  final detail = _selectedSubject != null
                      ? _SubjectGradesView(
                          key: ValueKey(_selectedSubject),
                          subject: _selectedSubject!,
                          groupAverage: _selectedGroupAvg,
                        )
                      : Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.school_outlined,
                                size: 52,
                                color: Theme.of(context).colorScheme.onSurface
                                    .withValues(alpha: 0.2),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'select_subject'.i18n,
                                style: TextStyle(
                                  fontWeight: FontWeight.w500,
                                  color: Theme.of(context).colorScheme.onSurface
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                            ],
                          ),
                        );
                  if (_split) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 9, child: subjectsTab),
                        VerticalDivider(
                          width: 1,
                          color: colorScheme.onSurface.withValues(alpha: .08),
                        ),
                        Expanded(flex: 11, child: detail),
                      ],
                    );
                  }
                  return TabBarView(
                    controller: _tabController,
                    // no swiping into an empty "choose a subject" page
                    physics: _selectedSubject == null
                        ? const NeverScrollableScrollPhysics()
                        : null,
                    children: [subjectsTab, detail],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
// ─── Tab 0: Tantárgyak ───────────────────────────────────────────────────────

class _SubjectsTab extends StatelessWidget {
  const _SubjectsTab({
    required this.gradeProvider,
    required this.settings,
    required this.subjects,
    required this.subjectAvgMap,
    required this.currentAvg,
    required this.prevAvg,
    required this.totalClassAvg,
    required this.subjectAvg,
    required this.filteredGrades,
    required this.periodDays,
    required this.currentPeriodKey,
    required this.onPeriodTap,
    required this.onSubjectTap,
    required this.onShowStats,
    this.bottomExtra = 0.0,
  });

  final GradeProvider gradeProvider;
  final SettingsProvider settings;
  final List<GradeSubject> subjects;
  final Map<GradeSubject, double> subjectAvgMap;
  final double currentAvg, prevAvg, totalClassAvg, subjectAvg;
  final List<Grade> filteredGrades;
  final int periodDays;
  final String currentPeriodKey;
  final VoidCallback onPeriodTap;
  final void Function(GradeSubject, double) onSubjectTap;
  final ValueChanged<List<Grade>> onShowStats;
  final double bottomExtra;

  @override
  Widget build(BuildContext context) {
    return TintaRefresh(
      onRefresh: () => gradeProvider.fetch(),
      color: Theme.of(context).colorScheme.secondary,
      child: ListView(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom + 72 + bottomExtra,
        ),
        physics: const TintaScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        children: [
          if (currentAvg > 0)
            _HeroCard(
              trend: averageTrend(filteredGrades),
              currentAvg: currentAvg,
              prevAvg: prevAvg,
              totalClassAvg: totalClassAvg,
              subjectAvg: subjectAvg,
              currentPeriodKey: currentPeriodKey,
              onPeriodTap: onPeriodTap,
              onShowStats: () => onShowStats(filteredGrades),
            ),
          // bukás csak az egész évre értelmes, egy 30 napos átlagra nem
          if (periodDays == 0) FailWarning(subjectAvgs: subjectAvgMap),
          // ösztöndíj-becslés: csak az egész év átlaga számít
          if (periodDays == 0)
            LiveTour.target(
              "scholarship",
              ScholarshipCard(average: subjectAvg),
            ),
          const SizedBox(height: 8),
          if (subjects.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Center(
                child: Text(
                  'empty'.i18n,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface
                        .withValues(alpha: 0.4),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            )
          else
            ...subjects.map((subject) {
              final avg = subjectAvgMap[subject] ?? 0.0;
              final nullAvg = GroupAverage(
                average: 0.0,
                subject: subject,
                uid: '0',
              );
              final dkt = DktSubjectAverage.find(
                gradeProvider.dktAverages,
                subject.id,
                subject.name,
              );
              var groupAvg = gradeProvider.groupAverages
                  .firstWhere(
                    (ga) => ga.subject == subject,
                    orElse: () => nullAvg,
                  )
                  .average;
              // KRÉTA may hide class averages; DKT still has them.
              if (groupAvg == 0.0) groupAvg = dkt?.classAverage ?? 0.0;

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(
                      glassRadius(context, 16),
                    ),
                    border: Border.fromBorderSide(glassHairline(context)),
                    boxShadow: settings.shadowEffect
                        ? [
                            BoxShadow(
                              offset: const Offset(0, 4),
                              blurRadius: 10,
                              color: Theme.of(context).shadowColor,
                            ),
                          ]
                        : null,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 4,
                      horizontal: 4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GradeSubjectTile(
                          subject,
                          average: avg,
                          // az osztályátlag csak a tárgy oldalán látszik,
                          // felirattal (a listán összekeverhető volt)
                          groupAverage: 0.0,
                          onTap: () {
                            performHapticFeedback(settings.vibrate);
                            onSubjectTap(subject, groupAvg);
                          },
                        ),
                        if (dkt != null) _DktAverageLine(dkt),
                      ],
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

/// "Osztály 3,34 · Évfolyam 3,89" under a subject (data from DKT).
class _DktAverageLine extends StatelessWidget {
  const _DktAverageLine(this.dkt);

  final DktSubjectAverage dkt;

  @override
  Widget build(BuildContext context) {
    final comma = I18n.of(context).locale.languageCode != "en";
    String fmt(double v) {
      final t = v.toStringAsFixed(2);
      return comma ? t.replaceAll(".", ",") : t;
    }

    final parts = [
      if (dkt.classAverage != null)
        "${"dkt_class_avg".i18n} ${fmt(dkt.classAverage!)}",
      if (dkt.yearAverage != null)
        "${"dkt_year_avg".i18n} ${fmt(dkt.yearAverage!)}",
    ];
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Text(
        parts.join("  ·  "),
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w500,
          color: cs.onSurface.withValues(alpha: 0.6),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

// ─── Hero card ───────────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.trend,
    required this.currentAvg,
    required this.prevAvg,
    required this.totalClassAvg,
    required this.subjectAvg,
    required this.currentPeriodKey,
    required this.onPeriodTap,
    required this.onShowStats,
  });

  final List<double> trend;
  final double currentAvg, prevAvg, totalClassAvg, subjectAvg;
  final String currentPeriodKey;
  final VoidCallback onPeriodTap;
  final VoidCallback onShowStats;

  @override
  Widget build(BuildContext context) {
    final onColor = Theme.of(context).colorScheme.onPrimaryContainer;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: LiveTour.target(
        "grades_avg",
        Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(28),
          ),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Main row: avg + badges ──
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Label + avg
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'your_average'.i18n,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: onColor.withValues(alpha: 0.6),
                        ),
                      ),
                      const SizedBox(height: 1),
                      _CountUpAverage(
                        value: currentAvg,
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                          color: onColor,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Right side: TrendDisplay + badges
                  if (prevAvg > 0 && currentAvg != prevAvg) ...[
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TrendDisplay(previous: prevAvg, current: currentAvg),
                        _BadgeLabel('trend_30d'.i18n, onColor),
                      ],
                    ),
                    const SizedBox(width: 4),
                  ],
                  if (subjectAvg > 0) ...[
                    _Badge(
                      icon: Icons.menu_book_rounded,
                      value: subjectAvg,
                      label: 'subject_avg_short'.i18n,
                      onColor: onColor,
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (totalClassAvg >= 1.0)
                    _Badge(
                      icon: Icons.group_rounded,
                      value: totalClassAvg,
                      label: 'class_avg_short'.i18n,
                      onColor: onColor,
                    ),
                ],
              ),
              if (trend.length >= 2) ...[
                const SizedBox(height: 10),
                AverageSparkline(
                  points: trend,
                  color: onColor.withValues(alpha: 0.8),
                ),
              ],
              const SizedBox(height: 14),
              // ── Bottom row: period chip + stats ──
              Row(
                children: [
                  GestureDetector(
                    onTap: onPeriodTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: onColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            size: 14,
                            color: onColor.withValues(alpha: 0.75),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            currentPeriodKey.i18n,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: onColor.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: onShowStats,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: onColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.bar_chart_rounded,
                            size: 15,
                            color: onColor.withValues(alpha: 0.8),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'stats'.i18n,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: onColor.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({
    required this.icon,
    required this.value,
    required this.label,
    required this.onColor,
  });
  final IconData icon;
  final double value;
  final String label;
  final Color onColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: onColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: onColor.withValues(alpha: 0.55)),
          const SizedBox(height: 3),
          Text(
            formatAverage(value),
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              height: 1.0,
              color: onColor,
            ),
          ),
          _BadgeLabel(label, onColor),
        ],
      ),
    );
  }
}

/// Tiny caption under a header number ("30 napja", "tárgyak átl.").
class _BadgeLabel extends StatelessWidget {
  const _BadgeLabel(this.text, this.onColor);
  final String text;
  final Color onColor;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 3),
    child: Text(
      text,
      maxLines: 1,
      style: TextStyle(
        fontSize: 11,
        height: 1.0,
        color: onColor.withValues(alpha: 0.7),
      ),
    ),
  );
}

/// The big average; counts up from 0 the first time per app launch.
class _CountUpAverage extends StatefulWidget {
  const _CountUpAverage({required this.value, required this.style});
  final double value;
  final TextStyle style;

  @override
  State<_CountUpAverage> createState() => _CountUpAverageState();
}

class _CountUpAverageState extends State<_CountUpAverage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_c.status == AnimationStatus.dismissed) {
      if (MediaQuery.of(context).disableAnimations ||
          !MotionOnce.shouldPlay('grades')) {
        _c.value = 1.0;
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
    animation: _c,
    builder: (context, _) {
      final t = Curves.easeOutCubic.transform(_c.value);
      final v = widget.value * t;
      return Text(t == 0 ? '0,00' : formatAverage(v), style: widget.style);
    },
  );
}

// ─── Tab 1: Jegyek (subject detail) ──────────────────────────────────────────

class _SubjectGradesView extends StatelessWidget {
  const _SubjectGradesView({
    super.key,
    required this.subject,
    required this.groupAverage,
  });

  final GradeSubject subject;
  final double groupAverage;

  bool _canShowGraph(List<Grade> grades) {
    final mid = grades.where((g) => g.type == GradeType.midYear).toList();
    if (mid.length < 2) return false;
    final ms = mid.map((g) => g.date.millisecondsSinceEpoch);
    return ms.reduce(max) - ms.reduce(min) >=
        const Duration(days: 5).inMilliseconds;
  }

  @override
  Widget build(BuildContext context) {
    final gradeProvider = Provider.of<GradeProvider>(context);
    final calcProvider = Provider.of<GradeCalculatorProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);

    final isCalcMode = calcProvider.ghosts.isNotEmpty;
    final raw = isCalcMode ? calcProvider.grades : gradeProvider.grades;
    final subjectGrades = raw.where((g) => g.subject == subject).toList()
      ..sort((a, b) => -a.date.compareTo(b.date));

    final midYear = subjectGrades
        .where(
          (g) =>
              g.type == GradeType.midYear ||
              (isCalcMode && g.type == GradeType.ghost),
        )
        .toList();
    final average = AverageHelper.averageEvals(midYear);
    // a provider tárgya friss (a megnyitáskor kapott [subject] másolat)
    final customRounding = gradeProvider.customRoundingOf(subject.id);
    final threshold = AverageHelper.roundingThreshold(
      customRounding,
      settings.rounding,
    );

    final latestDate = subjectGrades.isNotEmpty
        ? subjectGrades
              .map((g) => g.date)
              .reduce((a, b) => a.isAfter(b) ? a : b)
        : DateTime.now();
    final prevAvg = AverageHelper.averageEvals(
      midYear
          .where(
            (g) =>
                g.date.isBefore(latestDate.subtract(const Duration(days: 30))),
          )
          .toList(),
    );

    // Separate ghost grades from regular grades
    final ghostTiles = <Widget>[];
    final regularTiles = <Widget>[];
    for (final grade in subjectGrades) {
      if (grade.type == GradeType.ghost) {
        ghostTiles.add(GradeTile(grade, viewOverride: true));
      } else if (grade.type == GradeType.midYear) {
        regularTiles.add(GradeViewable(grade));
      } else {
        regularTiles.add(
          CertificationTile(
            grade,
            padding: EdgeInsets.only(
              bottom: 8,
              top: subjectGrades.first.id == grade.id ? 0 : 8,
            ),
            newStyle: true,
          ),
        );
      }
    }

    return SubjectGradesContainer(
      child: ListView(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.of(context).padding.bottom + 72,
        ),
        physics: const TintaScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        children: [
          const SizedBox(height: 8),

          // ── Header ──
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        subject.renamedTo ?? subject.name.capital(),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          fontStyle:
                              settings.renamedSubjectsItalics &&
                                  subject.isRenamed
                              ? FontStyle.italic
                              : null,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        Presentation.teacher(
                          (subject.teacher?.isRenamed ?? false) &&
                                  settings.renamedTeachersEnabled
                              ? subject.teacher?.renamedTo
                              : subject.teacher?.name.capital(),
                        ),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Theme.of(context).colorScheme.onSurface
                              .withValues(alpha: 0.55),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        if (average > 0 &&
                            prevAvg > 0 &&
                            average != prevAvg) ...[
                          TrendDisplay(current: average, previous: prevAvg),
                          const SizedBox(width: 6),
                        ],
                        if (average > 0) AverageDisplay(average: average),
                      ],
                    ),
                    const SizedBox(height: 8),
                    _RoundingRow(
                      subject: subject,
                      threshold: threshold,
                      custom: customRounding != null,
                      mark: AverageHelper.roundAverage(average, threshold),
                    ),
                    // osztályátlag külön, felirattal: ne legyen összekeverhető
                    // a saját átlaggal (eddig keretes szám volt mellette)
                    if (groupAverage > 0) ...[
                      const SizedBox(height: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.group_rounded,
                            size: 14,
                            color: Theme.of(context).colorScheme.onSurface
                                .withValues(alpha: 0.5),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${'class_avg_full'.i18n} ${formatAverage(groupAverage)}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface
                                  .withValues(alpha: 0.55),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // ── Graph ──
          if (_canShowGraph(subjectGrades)) ...[
            const SizedBox(height: 12),
            Panel(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 12, 4),
                child: GradeGraph(
                  subjectGrades,
                  classAvg: groupAverage,
                  roundingThreshold: threshold,
                  classByMonth: DktMonthlyAverage.classByMonth(
                    gradeProvider.dktMonthly,
                    subject.id,
                    subject.name,
                  ),
                ),
              ),
            ),
          ],

          // ── Jegyeloszlás (összecsukva) ──
          if (midYear.length >= 2) ...[
            const SizedBox(height: 12),
            SubjectGradeDistribution(grades: midYear),
          ],

          // ── Ghost grade tiles (above regular) ──
          if (ghostTiles.isNotEmpty) ...[
            const SizedBox(height: 12),
            Panel(
              child: Column(
                children: [
                  const SizedBox(height: 4),
                  ...ghostTiles,
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ],

          // ── Regular grade tiles ──
          if (regularTiles.isNotEmpty) ...[
            const SizedBox(height: 12),
            Panel(
              child: Column(
                children: [
                  const SizedBox(height: 4),
                  ...regularTiles,
                  const SizedBox(height: 4),
                ],
              ),
            ),
          ],

          SizedBox(height: isCalcMode ? 269 : 0),
        ],
      ),
    );
  }
}

/// "Kerekítés 0,51 · egyéni → 5" a tárgy oldalán; koppintásra a tárgy saját
/// kerekítése állítható (vagy vissza az alapértelmezettre).
class _RoundingRow extends StatelessWidget {
  const _RoundingRow({
    required this.subject,
    required this.threshold,
    required this.custom,
    required this.mark,
  });

  final GradeSubject subject;
  final double threshold;
  final bool custom;
  final int mark;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface
        .withValues(alpha: .55);
    final style = TextStyle(
      fontSize: 12.5,
      fontWeight: FontWeight.w600,
      color: muted,
    );
    final value = threshold.toStringAsFixed(2).replaceAll('.', ',');

    return Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () {
          performHapticFeedback(
            Provider.of<SettingsProvider>(context, listen: false).vibrate,
          );
          SettingsHelper.subjectRounding(context, subject);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.tune_rounded, size: 14, color: muted),
              const SizedBox(width: 4),
              Text(
                'rounding_row'.i18n.fill([
                  custom ? '$value · ${'rounding_own'.i18n}' : value,
                ]),
                style: style,
              ),
              if (mark > 0) ...[
                Icon(Icons.arrow_forward_rounded, size: 13, color: muted),
                const SizedBox(width: 2),
                Text(
                  '$mark',
                  style: style.copyWith(
                    color: gradeColor(
                      context: context,
                      value: mark,
                      threshold: threshold,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
