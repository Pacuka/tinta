import 'package:folio/helpers/family_accounts.dart';
import 'package:flutter/material.dart';
import 'package:folio_mobile_ui/common/adaptive_icons.dart';
import 'package:folio_mobile_ui/common/ink_motion.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/helpers/children_overview.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/models/user.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio/utils/format.dart';
import 'package:folio_mobile_ui/common/profile_image/profile_image.dart';
import 'package:i18n_extension/i18n_extension.dart' show I18n;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'children_page.i18n.dart';

/// Parents with several children: a summary only. On top every child's
/// upcoming tests and homework, below one card of numbers per child (new
/// grades, absences, notes, homework, unread messages). The details are in
/// the app itself after switching child (profile picture on the home page).
class ChildrenPage extends StatefulWidget {
  const ChildrenPage({super.key});

  /// Parent accounts that get the overview (at least two of them), one per
  /// child even when both parents are logged in.
  static List<User> parentAccounts(UserProvider users) => onePerChild(
      users.getUsers().where((u) => u.role == Role.parent && !u.isDemo),
      selectedId: users.id);

  static bool shown(UserProvider users) => parentAccounts(users).length >= 2;

  @override
  State<ChildrenPage> createState() => _ChildrenPageState();
}

class _ChildrenPageState extends State<ChildrenPage> {
  final Map<String, ChildSummary> _data = {};
  bool _refreshing = false;
  DateTime? _refreshedAt;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = Provider.of<DatabaseProvider>(context, listen: false);
    final users = Provider.of<UserProvider>(context, listen: false);
    for (final u in ChildrenPage.parentAccounts(users)) {
      final s = await ChildSummary.load(db, u.id);
      if (!mounted) return;
      setState(() => _data[u.id] = s);
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    final users = Provider.of<UserProvider>(context, listen: false);
    await refreshOtherChildren(
      accounts: ChildrenPage.parentAccounts(users),
      selectedId: users.id,
      settings: Provider.of<SettingsProvider>(context, listen: false),
      database: Provider.of<DatabaseProvider>(context, listen: false),
    );
    if (!mounted) return;
    await _load();
    if (mounted) {
      setState(() {
        _refreshing = false;
        _refreshedAt = DateTime.now();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final users = Provider.of<UserProvider>(context);
    final accounts = ChildrenPage.parentAccounts(users);
    final cs = Theme.of(context).colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final muted = TextStyle(color: cs.onSurfaceVariant, fontSize: 13);

    final cards = [
      for (final u in accounts)
        _ChildCard(
            user: u, hint: accountHint(u, accounts), data: _data[u.id]),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: TintaRefresh(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(AdaptiveIcons.back),
                  ),
                  Expanded(
                    child: Text(
                      "children_title".i18n,
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: "children_refresh".i18n,
                    onPressed: _refreshing ? null : _refresh,
                    icon: _refreshing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  _refreshedAt == null
                      ? "children_stored".i18n
                      : "children_refreshed"
                          .i18n
                          .fill([DateFormat("HH:mm").format(_refreshedAt!)]),
                  style: muted,
                ),
              ),
              const SizedBox(height: 16),
              _UpcomingPanel(accounts: accounts, data: _data),
              const SizedBox(height: 12),
              if (wide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(child: cards[i]),
                    ],
                  ],
                )
              else
                for (final c in cards) ...[c, const SizedBox(height: 12)],
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text("children_hint".i18n, style: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({required this.user, required this.data, this.hint});

  final User user;

  /// The school, when the same child is in two of them.
  final String? hint;
  final ChildSummary? data;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = data;
    final name = user.displayName;
    final muted = TextStyle(color: cs.onSurfaceVariant, fontSize: 13);

    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: glassHairline(context),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              ProfileImage(
                name: user.shortName,
                radius: 20,
                role: Role.parent,
                backgroundColor: cs.tertiary,
                profilePictureString: user.picture,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700)),
                    if (hint != null)
                      Text(hint!,
                          overflow: TextOverflow.ellipsis, style: muted),
                    if (d != null)
                      Text(
                          d.today.isEmpty
                              ? "no_lessons_today".i18n
                              : "lessons_today".i18n.fill([
                                  d.today.length,
                                  DateFormat("H:mm").format(d.dayEnd!)
                                ]),
                          style: muted),
                  ],
                ),
              ),
            ]),
            const SizedBox(height: 12),
            if (d == null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              LayoutBuilder(builder: (context, box) {
                // three equal columns
                final w = (box.maxWidth - 16) / 3;
                final stats = <Widget>[
                  _Stat(d.newGrades, "stat_new_grades".i18n,
                      highlight: d.newGrades > 0),
                  _Stat(d.absences, "stat_absences".i18n),
                  if (d.unexcused > 0)
                    _Stat(d.unexcused, "stat_unexcused".i18n,
                        color: cs.error),
                  if (d.pending > 0)
                    _Stat(d.pending, "stat_pending".i18n),
                  _Stat(d.notes, "stat_notes".i18n,
                      highlight: d.newNotes > 0),
                  _Stat(d.homework, "stat_homework".i18n),
                  if (d.unreadMessages > 0)
                    _Stat(d.unreadMessages, "stat_unread".i18n,
                        highlight: true),
                ];
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    // same height for all: room for a two-line label
                    for (final st in stats)
                      SizedBox(
                          width: w,
                          height: MediaQuery.textScalerOf(context).scale(94),
                          child: st),
                  ],
                );
              }),
          ],
        ),
      ),
    );
  }
}

/// A number with a label under it ("3 / új jegy").
class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, {this.highlight = false, this.color});

  final int value;
  final String label;
  final bool highlight;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = color ?? (highlight ? cs.onSecondaryContainer : cs.onSurface);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: highlight
            ? cs.secondaryContainer
            : cs.surfaceContainerHighest.withValues(alpha: .5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text("$value",
              style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: fg,
                  fontFeatures: const [FontFeature.tabularFigures()])),
          Text(label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: (color ?? cs.onSurfaceVariant))),
        ],
      ),
    );
  }
}

/// "Közelgő": every child's tests and homework of the next two weeks in one
/// list, soonest first, each with the child's name.
class _UpcomingPanel extends StatelessWidget {
  const _UpcomingPanel({required this.accounts, required this.data});

  final List<User> accounts;
  final Map<String, ChildSummary> data;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rows = <(User, UpcomingItem)>[
      for (final u in accounts)
        for (final i in data[u.id]?.upcoming ?? const <UpcomingItem>[])
          (u, i),
    ]..sort((a, b) => a.$2.date.compareTo(b.$2.date));
    final muted = TextStyle(color: cs.onSurfaceVariant, fontSize: 13);
    final day = DateFormat.MMMd(I18n.locale.languageCode);

    return Material(
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: glassHairline(context),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("upcoming".i18n,
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            Text("upcoming_desc".i18n, style: muted),
            const SizedBox(height: 8),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text("upcoming_none".i18n, style: muted),
              ),
            for (final (u, i) in rows.take(10))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  SizedBox(
                    width: 64,
                    child: Text(day.format(i.date), style: muted),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: cs.secondaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    constraints: const BoxConstraints(maxWidth: 190),
                    child: Text(withHint(u.shortName, u, accounts),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: cs.onSecondaryContainer)),
                  ),
                  const SizedBox(width: 10),
                  Icon(
                      i.exam
                          ? Icons.edit_note_rounded
                          : Icons.home_work_outlined,
                      size: 18,
                      color: i.exam ? Colors.deepOrange : cs.onSurfaceVariant),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text.rich(
                      TextSpan(children: [
                        TextSpan(
                            text: i.subject.capital(),
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        TextSpan(
                            text: i.exam
                                ? " – ${i.what.isNotEmpty ? i.what : "upcoming_test".i18n}"
                                : " – ${"upcoming_homework".i18n}",
                            style: muted),
                      ]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
              ),
            if (rows.length > 10)
              Text("upcoming_more".i18n.fill([rows.length - 10]), style: muted),
          ],
        ),
      ),
    );
  }
}
