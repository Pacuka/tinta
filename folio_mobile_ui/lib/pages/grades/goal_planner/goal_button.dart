import 'package:folio_mobile_ui/screens/navigation/large_layout.dart';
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
class GoalButton extends StatefulWidget {
  const GoalButton({super.key, required this.subject, required this.color});

  final GradeSubject subject;
  final Color color;

  @override
  State<GoalButton> createState() => _GoalButtonState();
}

class _GoalButtonState extends State<GoalButton> {
  bool _hasPlan = false;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  @override
  void didUpdateWidget(covariant GoalButton old) {
    super.didUpdateWidget(old);
    if (old.subject.id != widget.subject.id) _refresh();
  }

  Future<bool> _refresh() async {
    final db = Provider.of<DatabaseProvider>(context, listen: false);
    final user = Provider.of<UserProvider>(context, listen: false);
    if (user.id == null) return false;
    Map<String, String> plans;
    try {
      plans = await db.userQuery.subjectGoalPlans(userId: user.id!);
    } catch (_) {
      plans = {}; // még nincs adatsor (pl. demó módban)
    }
    final has = (plans[widget.subject.id] ?? '') != '';
    if (mounted) setState(() => _hasPlan = has);
    return has;
  }

  Future<void> _openState() async {
    await Navigator.of(context).push(CupertinoPageRoute(
        builder: (_) => PhoneColumn(child: GoalStateScreen(subject: widget.subject))));
    await _refresh(); // a célt ott törölni is lehet
  }

  Future<void> _onTap() async {
    if (_hasPlan) return _openState();
    await GoalTrackPopup.show(context, subject: widget.subject);
    // Ha most tűzött ki célt, rögtön mutassuk meg, hol tart.
    if (await _refresh() && mounted) await _openState();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _onTap,
      child: Padding(
        // 44pt tap target (Apple HIG); the visible button stays 34pt
        padding: const EdgeInsets.all(5.0),
        child: Container(
        padding: const EdgeInsets.all(8.0),
        decoration: BoxDecoration(
          color: widget.color.withValues(alpha: _hasPlan ? 0.30 : 0.15),
          borderRadius: BorderRadius.circular(12.0),
        ),
        child: Icon(
          _hasPlan ? Icons.track_changes_rounded : Icons.flag_outlined,
          size: 18.0,
          color: widget.color,
        ),
      )),
    );
  }
}
