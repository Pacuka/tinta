import 'package:folio_mobile_ui/screens/navigation/large_layout.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio_mobile_ui/common/average_display.dart';
import 'package:folio_mobile_ui/pages/grades/goal_planner/goal_state_screen.i18n.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:folio_mobile_ui/pages/grades/goal_planner/goal_state_screen.dart';
import 'package:folio/helpers/grade_insights.dart';
import 'package:folio_mobile_ui/common/tinta_dialog.dart';
import 'package:provider/provider.dart';

class GoalCompleteModal extends StatelessWidget {
  const GoalCompleteModal(
    this.subject, {
    super.key,
    required this.user,
    required this.database,
    required this.goalAverage,
    required this.beforeAverage,
    required this.averageDifference,
    this.days = 1,
  });

  final UserProvider user;
  final DatabaseProvider database;
  final GradeSubject subject;

  final double goalAverage;
  final double beforeAverage;
  final double averageDifference;

  /// Hány nap telt el a cél kitűzése óta (eddig fixen „20” volt).
  final int days;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final onColor = cs.onPrimaryContainer;
    final text = AppColors.of(context).text;

    return TintaDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28.0)),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // ── Az elért cél: mint az „Átlagod” kártya, konfettivel ──
            Container(
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: BorderRadius.circular(20.0),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: Opacity(
                      opacity: 0.35,
                      child: Image.asset(
                        'assets/images/static_confetti.png',
                        fit: BoxFit.cover,
                        alignment: Alignment.topCenter,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18.0),
                    child: Column(
                      children: [
                        Text(
                          'goal_label'.i18n,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: onColor.withValues(alpha: 0.6),
                          ),
                        ),
                        Text(
                          formatAverage(goalAverage),
                          style: TextStyle(
                            fontSize: 52.0,
                            fontWeight: FontWeight.w800,
                            height: 1.1,
                            color: onColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16.0),
            Text(
              'congrats_title'.i18n,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22.0,
                fontWeight: FontWeight.w800,
                height: 1.2,
                color: text,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              'goal_reached'.i18n.fill([days.toString()]),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w500,
                color: text.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 14.0),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'started_at'.i18n,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w600,
                    color: text.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(width: 6.0),
                AverageDisplay(average: beforeAverage),
              ],
            ),
            const SizedBox(height: 6.0),
            Text(
              'improved_by'.i18n.fill([
                '${averageDifference.toStringAsFixed(2).replaceAll('.', ',')}%',
              ]),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.0,
                fontWeight: FontWeight.w600,
                color: text.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 20.0),
            _ModalButton(
              label: 'detailed_stats'.i18n,
              color: cs.secondary,
              // a betű a gomb színéhez igazodik (Kobaltban az onSecondary
              // világos volt a világos gombon)
              textColor: ThemeData.estimateBrightnessForColor(cs.secondary) ==
                      Brightness.light
                  ? Colors.black87
                  : Colors.white,
              onTap: () {
                // „Részletes statisztikám” → a cél állása oldal
                Navigator.of(context).pop();
                Navigator.of(context).push(CupertinoPageRoute(
                    builder: (_) => PhoneColumn(child: GoalStateScreen(subject: subject))));
              },
            ),
            const SizedBox(height: 8.0),
            _ModalButton(
              label: 'later'.i18n,
              color: text.withValues(alpha: 0.08),
              textColor: text,
              onTap: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }

  static Future<T?> show<T>(
    GradeSubject subject, {
    required BuildContext context,
  }) async {
    UserProvider user = Provider.of<UserProvider>(context, listen: false);
    DatabaseProvider db = Provider.of<DatabaseProvider>(context, listen: false);

    var goalAvgRes = await db.userQuery.subjectGoalAverages(userId: user.id!);
    var beforeAvgRes = await db.userQuery.subjectGoalBefores(userId: user.id!);

    String? goalAvgStr = goalAvgRes[subject.id];
    String? beforeAvgStr = beforeAvgRes[subject.id];
    double goalAvg = double.parse(goalAvgStr ?? '0.0');
    double beforeAvg = double.parse(beforeAvgStr ?? '0.0');

    double avgDifference = ((goalAvg - beforeAvg) / beforeAvg.abs()) * 100;

    final pinRes = await db.userQuery.subjectGoalPinDates(userId: user.id!);
    final pinDate = DateTime.tryParse(pinRes[subject.id] ?? '');
    final days = pinDate == null
        ? 1
        : DateTime.now().difference(pinDate).inDays.clamp(1, 9999);

    return showDialog<T?>(
      // ignore: use_build_context_synchronously
      context: context,
      builder: (context) => GoalCompleteModal(
        subject,
        user: user,
        database: db,
        goalAverage: goalAvg,
        beforeAverage: beforeAvg,
        averageDifference: avgDifference,
        days: days,
      ),
      barrierDismissible: false,
    );
  }
}

class _ModalButton extends StatelessWidget {
  const _ModalButton({
    required this.label,
    required this.color,
    required this.textColor,
    required this.onTap,
  });

  final String label;
  final Color color;
  final Color textColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 13.0),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(16.0),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ),
      );
}
