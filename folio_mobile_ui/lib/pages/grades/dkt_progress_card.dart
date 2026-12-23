import 'package:flutter/material.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/models/user.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio_kreta_api/client/api.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_mobile_ui/common/tinta_dialog.dart';
import 'package:folio_mobile_ui/pages/grades/dkt_progress_card.i18n.dart';
import 'package:provider/provider.dart';

/// What DKT tells about the student (gamifikáció + homework report).
class DktProgress {
  const DktProgress(
      {this.level = 0,
      this.points = 0,
      this.toNext = 0,
      this.rank = 0,
      this.hwDone = 0,
      this.hwAll = 0});

  final int level, points, toNext, rank, hwDone, hwAll;

  /// Only homework handed in through DKT counts: most schools don't use
  /// that, so "0/45" would look like nothing was done. Hidden at 0.
  bool get showHw => hwAll > 0 && hwDone > 0;

  /// The demo account's card (made-up numbers).
  static const demo = DktProgress(
      level: 3, points: 240, toNext: 60, rank: 2, hwDone: 18, hwAll: 21);

  bool get isEmpty => level <= 0 && !showHw;

  static int _i(dynamic m, String k) =>
      m is Map && m[k] is num ? (m[k] as num).toInt() : 0;

  factory DktProgress.fromJson(dynamic game, dynamic hw) => DktProgress(
        level: _i(game, "szint"),
        points: _i(game, "megszerzettPontok"),
        toNext: _i(game, "kovetkezoSzinthezSzuksegesPontok"),
        rank: _i(game, "ranglistaHelyezesOsztalyonBeluli"),
        hwDone: _i(hw, "beadottHaziFeladatokSzama"),
        hwAll: _i(hw, "osszesHaziFeladatSzama"),
      );
}

/// DKT level, points, rank in class and homework ratio on the Grades page.
/// Students only; asked once per app launch.
class DktProgressCard extends StatefulWidget {
  const DktProgressCard({super.key});

  @override
  State<DktProgressCard> createState() => _DktProgressCardState();
}

class _DktProgressCardState extends State<DktProgressCard> {
  static final Map<String, DktProgress> _cache = {};
  static final Set<String> _asked = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final user = Provider.of<UserProvider>(context, listen: false).user;
    if (user == null || user.role != Role.student) return;
    if (!_asked.add(user.id)) return;
    if (user.isDemo) {
      // made-up numbers, so the demo shows the card too
      _cache[user.id] = DktProgress.demo;
      if (mounted) setState(() {});
      return;
    }
    final kreta = Provider.of<KretaClient>(context, listen: false);
    final base = "${BaseKreta.kreta(user.instituteCode)}/dktapi/intezmenyek/tanulok";
    final h = <String, String>{"X-version": "2"};
    try {
      final r = await Future.wait([
        kreta.getAPI("$base/gamifikacio/profil", headers: {...h}, optional: true),
        kreta.getAPI("$base/tanulmanyi/riport/hazifeladat/szamossag",
            headers: {...h}, optional: true),
      ]);
      final p = DktProgress.fromJson(r[0], r[1]);
      if (!p.isEmpty) _cache[user.id] = p;
    } catch (_) {
      _asked.remove(user.id); // try again next time
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (!context.select<SettingsProvider, bool>((s) => s.showDktProgress)) {
      return const SizedBox.shrink();
    }
    final id = Provider.of<UserProvider>(context).id;
    final p = id == null ? null : _cache[id];
    if (p == null) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final accent = cs.secondary;
    final muted = cs.onSurface.withValues(alpha: 0.6);
    // The rank leads: "1. szint" alone sounds like a beginner.
    final title = p.rank > 0
        ? "dkt_rank".i18n.fill([p.rank])
        : p.level > 0
            ? "dkt_points".i18n.fill([p.points])
            : "dkt_hw".i18n.fill([p.hwDone, p.hwAll]);
    final sub = [
      if (p.level > 0)
        p.rank > 0
            ? "dkt_points_level".i18n.fill([p.points, p.level])
            : "dkt_level_only".i18n.fill([p.level]),
      if (p.level > 0 && p.showHw) "dkt_hw".i18n.fill([p.hwDone, p.hwAll]),
    ].join(" · ");

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 4),
      child: Material(
        color: Color.alphaBlend(accent.withValues(alpha: 0.10), cs.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(glassRadius(context, 16)),
          side: glassHairline(context),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => _showInfo(context),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Row(children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.18),
                    shape: BoxShape.circle),
                child: Icon(Icons.emoji_events_outlined,
                    size: 20, color: accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.13)),
                    if (sub.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(sub,
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: muted)),
                    ],
                    if (p.level > 0 && p.toNext > 0) ...[
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: p.points / (p.points + p.toNext),
                          minHeight: 5,
                          color: accent,
                          backgroundColor: accent.withValues(alpha: 0.15),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text("dkt_next".i18n.fill([p.toNext]),
                          style: TextStyle(fontSize: 12, color: muted)),
                    ],
                  ],
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  void _showInfo(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    showDialog(
      context: context,
      builder: (ctx) => TintaAlertDialog(
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(22.0))),
        icon: Icon(Icons.emoji_events_outlined, size: 32, color: cs.secondary),
        content: Text("dkt_info".i18n, style: const TextStyle(height: 1.35)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Provider.of<SettingsProvider>(context, listen: false)
                  .update(showDktProgress: false);
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text("dkt_hidden".i18n)));
            },
            child: Text("dkt_hide".i18n),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text("dkt_ok".i18n),
          ),
        ],
      ),
    );
  }
}
