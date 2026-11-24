import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio_mobile_ui/pages/grades/goal_planner/goal_state_screen.dart';
import 'package:folio_mobile_ui/pages/grades/goal_planner/goal_track_popup.dart';
import 'package:provider/provider.dart';

/// Célátlag gomb a tárgy fejlécében. Ha még nincs cél: zászló, ami a
/// célkitűzést nyitja; ha van: célkereszt, ami a cél állását mutatja.
class GoalButton extends StatelessWidget {
  const GoalButton({super.key, required this.subject, required this.color});

  final GradeSubject subject;
  final Color color;

  Future<bool> _hasPlan(BuildContext context) async {
    final db = Provider.of<DatabaseProvider>(context, listen: false);
    final user = Provider.of<UserProvider>(context, listen: false);
    if (user.id == null) return false;
    final plans = await db.userQuery.subjectGoalPlans(userId: user.id!);
    return (plans[subject.id] ?? '') != '';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _hasPlan(context),
      builder: (context, snap) {
        final hasPlan = snap.data ?? false;
        return GestureDetector(
          onTap: () => hasPlan
              ? Navigator.of(context).push(CupertinoPageRoute(
                  builder: (_) => GoalStateScreen(subject: subject)))
              : GoalTrackPopup.show(context, subject: subject),
          child: Container(
            padding: const EdgeInsets.all(8.0),
            decoration: BoxDecoration(
              color: color.withValues(alpha: hasPlan ? 0.30 : 0.15),
              borderRadius: BorderRadius.circular(12.0),
            ),
            child: Icon(
              hasPlan ? Icons.track_changes_rounded : Icons.flag_outlined,
              size: 18.0,
              color: color,
            ),
          ),
        );
      },
    );
  }
}
