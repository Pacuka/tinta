import 'package:folio/ui/tinta_scroll_physics.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/helpers/average_helper.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/providers/goal_provider.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:folio/helpers/grade_insights.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio_mobile_ui/common/ink_stroke.dart';
import 'package:folio_mobile_ui/common/progress_bar.dart';
import 'package:folio_mobile_ui/common/tinta_confirm.dart';
import 'package:folio_mobile_ui/pages/grades/goal_planner/goal_planner.dart';
import 'package:folio_mobile_ui/pages/grades/goal_planner/goal_state_screen.i18n.dart';
import 'package:folio_mobile_ui/pages/grades/goal_planner/goal_track_popup.dart';
import 'package:folio_mobile_ui/pages/grades/goal_planner/route_option.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'graph.dart';

class GoalStateScreen extends StatefulWidget {
  final GradeSubject subject;

  const GoalStateScreen({super.key, required this.subject});

  @override
  State<GoalStateScreen> createState() => _GoalStateScreenState();
}

class _GoalStateScreenState extends State<GoalStateScreen> {
  late UserProvider user;
  late DatabaseProvider db;
  late GradeProvider gradeProvider;
  late SettingsProvider settingsProvider;

  double currAvg = 0.0;
  double goalAvg = 0.0;
  double beforeAvg = 0.0;
  double afterAvg = 0.0;
  double avgDifference = 0;

  Plan? plan;

  DateTime goalPinDate = DateTime.now();

  void fetchGoalAverages() async {
    var goalAvgRes = await db.userQuery.subjectGoalAverages(userId: user.id!);
    var beforeAvgRes = await db.userQuery.subjectGoalBefores(userId: user.id!);

    goalPinDate = DateTime.parse((await db.userQuery
        .subjectGoalPinDates(userId: user.id!))[widget.subject.id]!);

    String? goalAvgStr = goalAvgRes[widget.subject.id];
    String? beforeAvgStr = beforeAvgRes[widget.subject.id];
    goalAvg = double.parse(goalAvgStr ?? '0.0');
    beforeAvg = double.parse(beforeAvgStr ?? '0.0');

    avgDifference = ((goalAvg - beforeAvg) / beforeAvg.abs()) * 100;

    setState(() {});
  }

  void fetchGoalPlan() async {
    var planRes = await db.userQuery.subjectGoalPlans(userId: user.id!);
    List prePlan = planRes[widget.subject.id]!.split(',');
    prePlan.removeLast();

    plan = Plan(
      prePlan.map((e) => int.parse(e)).toList(),
    );

    setState(() {});
  }

  List<Grade> getSubjectGrades(GradeSubject subject) => gradeProvider.grades
      .where((e) => e.subject == subject && e.type == GradeType.midYear)
      .toList();

  List<Grade> getAfterGoalGrades(GradeSubject subject) => gradeProvider.grades
      .where((e) => (e.subject == subject &&
          e.type == GradeType.midYear &&
          e.date.isAfter(goalPinDate)))
      .toList();

  @override
  void initState() {
    super.initState();
    user = Provider.of<UserProvider>(context, listen: false);
    db = Provider.of<DatabaseProvider>(context, listen: false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      fetchGoalAverages();
      fetchGoalPlan();
    });
  }

  @override
  Widget build(BuildContext context) {
    gradeProvider = Provider.of<GradeProvider>(context);
    settingsProvider = Provider.of<SettingsProvider>(context);

    var subjectGrades = getSubjectGrades(widget.subject).toList();
    currAvg = AverageHelper.averageEvals(subjectGrades);

    var afterGoalGrades = getAfterGoalGrades(widget.subject).toList();
    afterAvg = AverageHelper.averageEvals(afterGoalGrades);

    final cs = Theme.of(context).colorScheme;
    final onColor = cs.onPrimaryContainer;

    final Color averageColor = currAvg >= 1 && currAvg <= 5
        ? ColorTween(
                begin: settingsProvider.gradeColors[currAvg.floor() - 1],
                end: settingsProvider.gradeColors[currAvg.ceil() - 1])
            .transform(currAvg - currAvg.floor())!
        : cs.secondary;

    // haladás a kezdéstől a célig (nem a cél aránya)
    final double progress = goalAvg > beforeAvg
        ? ((currAvg - beforeAvg) / (goalAvg - beforeAvg)).clamp(0.0, 1.0)
        : 1.0;

    final bool down = avgDifference.isNegative;
    final Color diffColor =
        down ? Colors.redAccent.shade400 : Colors.greenAccent.shade700;

    final subjectName = (widget.subject.isRenamed
            ? widget.subject.renamedTo
            : widget.subject.name) ??
        'goal_planner_title'.i18n;

    return Scaffold(
      body: Column(
        children: [
          // ── Fejléc: mint a Jegyek oldalon ──
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius:
                  const BorderRadius.vertical(bottom: Radius.circular(28.0)),
            ),
            padding: EdgeInsets.fromLTRB(
                16, MediaQuery.of(context).padding.top + 12, 16, 14),
            child: Row(
              children: [
                // -5: the 44pt tap area must not move the visible button
                Transform.translate(
                  offset: const Offset(-5.0, 0),
                  child: _HeaderButton(
                    icon: Icons.arrow_back_ios_new_rounded,
                    color: onColor,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    subjectName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: onColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Transform.translate(
                  offset: const Offset(5.0, 0),
                  child: _HeaderButton(
                    icon: Icons.delete_outline_rounded,
                    color: onColor,
                    onTap: () => _confirmDelete(context),
                  ),
                ),
              ],
            ),
          ),
          const InkStroke(style: InkStyle.still),
          Expanded(
            child: ListView(
              physics: const TintaScrollPhysics(),
              // az alsó menüsor ne takarja el az utolsó kártyát
              padding: EdgeInsets.fromLTRB(
                  16, 8, 16, MediaQuery.of(context).padding.bottom + 117.0),
              children: [
                // ── Célod: nagy kártya, mint az „Átlagod” ──
                Container(
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(28),
                  ),
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'goal_label'.i18n,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: onColor.withValues(alpha: 0.6),
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                formatAverage(goalAvg),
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
                          _StatBadge(
                              value: beforeAvg,
                              label: 'start_short'.i18n,
                              onColor: onColor),
                          const SizedBox(width: 8),
                          _StatBadge(
                              value: currAvg,
                              label: 'current_short'.i18n,
                              onColor: onColor),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        (currAvg <= beforeAvg ? 'goal_fresh' : 'almost_there')
                            .i18n,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: onColor.withValues(alpha: 0.75),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ProgressBar(
                        value: progress,
                        backgroundColor: averageColor,
                        height: 10.0,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _Chip(
                            color: diffColor.withValues(alpha: 0.15),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  down
                                      ? Icons.trending_down_rounded
                                      : Icons.trending_up_rounded,
                                  size: 15,
                                  color: diffColor,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '${avgDifference.abs().toStringAsFixed(2).replaceAll('.', ',')}%',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: diffColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          _Chip(
                            color: onColor.withValues(alpha: 0.12),
                            onTap: () => GoalTrackPopup.show(context,
                                subject: widget.subject),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.edit_rounded,
                                    size: 14,
                                    color: onColor.withValues(alpha: 0.8)),
                                const SizedBox(width: 5),
                                Text(
                                  'change_it'.i18n,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: onColor.withValues(alpha: 0.8),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // ── Haladás: grafikon ──
                _Card(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'progress_title'.i18n,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (currAvg > beforeAvg) ...[
                        const SizedBox(height: 2),
                        Text(
                          'thats_progress'.i18n,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: cs.onSurface.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      GoalGraph(afterGoalGrades,
                          dayThreshold: 5, classAvg: goalAvg),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // ── Szükséges jegyek ──
                _Card(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'you_need'.i18n,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (plan != null) RouteOptionRow(plan: plan!),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showTintaConfirm(
      context,
      title: 'attention'.i18n,
      message: 'attention_body'.i18n,
      confirmLabel: 'delete'.i18n,
      cancelLabel: 'cancel'.i18n,
      destructive: true,
      fallback: (ctx) => AlertDialog(
        title: Text('attention'.i18n),
        content: Text('attention_body'.i18n),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('cancel'.i18n),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('delete'.i18n),
          ),
        ],
      ),
    );
    if (!ok || !context.mounted) return;
    await Provider.of<GoalProvider>(context, listen: false)
        .clearGoal(widget.subject);
    if (context.mounted) Navigator.of(context).pop();
  }
}

/// Kerek sarkú ikongomb a fejlécben (mint a Jegyek oldal gombjai).
class _HeaderButton extends StatelessWidget {
  const _HeaderButton(
      {required this.icon, required this.color, required this.onTap});

  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          // 44pt tap target (Apple HIG); the visible button stays 34pt
          padding: const EdgeInsets.all(5.0),
          child: Container(
          padding: const EdgeInsets.all(8.0),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12.0),
          ),
          child: Icon(icon, size: 18.0, color: color),
        )),
      );
}

/// Kis átlag-jelvény a cél kártyán (mint a „tárgyak átl.”).
class _StatBadge extends StatelessWidget {
  const _StatBadge(
      {required this.value, required this.label, required this.onColor});

  final double value;
  final String label;
  final Color onColor;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: onColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              value > 0 ? formatAverage(value) : '?',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                height: 1.0,
                color: onColor,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.0,
                  color: onColor.withValues(alpha: 0.7),
                ),
              ),
            ),
          ],
        ),
      );
}

class _Chip extends StatelessWidget {
  const _Chip({required this.color, required this.child, this.onTap});

  final Color color;
  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(14),
          ),
          child: child,
        ),
      );
}

/// Sima kártya, mint a tantárgylista elemei (Üvegben fénykeret).
class _Card extends StatelessWidget {
  const _Card({required this.child, required this.padding});

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(glassRadius(context, 16)),
        border: Border.fromBorderSide(glassHairline(context)),
        boxShadow: settings.shadowEffect
            ? [
                BoxShadow(
                  offset: const Offset(0, 4),
                  blurRadius: 10,
                  color: Theme.of(context).shadowColor,
                )
              ]
            : null,
      ),
      child: child,
    );
  }
}
