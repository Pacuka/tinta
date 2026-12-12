import 'package:flutter/material.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/helpers/children_overview.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/models/user.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio/ui/widgets/grade/grade_tile.dart';
import 'package:folio/utils/format.dart';
import 'package:folio_mobile_ui/common/account_switch.dart';
import 'package:folio_mobile_ui/common/profile_image/profile_image.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

/// Parents with several children: one card per child (today's lessons,
/// latest grades, exams, homework, absences, messages). Tapping a card
/// switches the app to that child.
class ChildrenPage extends StatefulWidget {
  const ChildrenPage({super.key, this.onOpened});

  /// Called after switching to a child (the navigation opens home).
  final VoidCallback? onOpened;

  /// Parent accounts that get the overview (at least two of them).
  static List<User> parentAccounts(UserProvider users) => users
      .getUsers()
      .where((u) => u.role == Role.parent && !u.isDemo)
      .toList();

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

  Future<void> _open(User u) async {
    await switchToAccount(context, u);
    widget.onOpened?.call();
  }

  @override
  Widget build(BuildContext context) {
    final users = Provider.of<UserProvider>(context);
    final accounts = ChildrenPage.parentAccounts(users);
    final cs = Theme.of(context).colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    final cards = [
      for (final u in accounts)
        _ChildCard(
          user: u,
          data: _data[u.id],
          selected: u.id == users.id,
          onOpen: () => _open(u),
        ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 140),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Gyermekek",
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                  IconButton(
                    tooltip: "Mindegyik frissítése",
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
              Text(
                _refreshedAt == null
                    ? "A telefonon tárolt adatok. Frissítéshez húzd le."
                    : "Frissítve: ${DateFormat("HH:mm").format(_refreshedAt!)}",
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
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
            ],
          ),
        ),
      ),
    );
  }
}

class _ChildCard extends StatelessWidget {
  const _ChildCard({
    required this.user,
    required this.data,
    required this.selected,
    required this.onOpen,
  });

  final User user;
  final ChildSummary? data;
  final bool selected;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final d = data;
    final name = user.displayName;
    final muted = TextStyle(color: cs.onSurfaceVariant, fontSize: 13);

    Widget row(IconData icon, String text, {Color? color}) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            Icon(icon, size: 18, color: color ?? cs.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
          ]),
        );

    return Material(
      // the same card colour and hairline as the other cards
      color: cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: glassHairline(context),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                ProfileImage(
                  name: name,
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
                      if (user.student.className != null)
                        Text(user.student.className!, style: muted),
                    ],
                  ),
                ),
                if (selected)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: cs.secondaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text("Kiválasztva",
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: cs.onSecondaryContainer)),
                  ),
              ]),
              if (d == null)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                row(
                    Icons.schedule_rounded,
                    d.today.isEmpty
                        ? "Ma nincs órája"
                        : "Ma ${d.today.length} órája van, "
                            "${DateFormat("H:mm").format(d.dayEnd!)}-ig"),
                if (d.recentGrades.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                      d.newGrades > 0
                          ? "Legutóbbi jegyek (${d.newGrades} új az elmúlt 7 napban)"
                          : "Legutóbbi jegyek",
                      style: muted),
                  for (final g in d.recentGrades)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(children: [
                        GradeValueWidget(g.value, size: 26),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            g.subject.renamedTo ?? g.subject.name.capital(),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(DateFormat("MMM d.", "hu").format(g.date),
                            style: muted),
                      ]),
                    ),
                ],
                if (d.exams.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text("Dolgozatok", style: muted),
                  for (final e in d.exams)
                    row(
                        Icons.edit_note_rounded,
                        "${e.subject.renamedTo ?? e.subject.name.capital()} · "
                        "${DateFormat("MMM d.", "hu").format(e.writeDate)}",
                        color: Colors.deepOrange),
                ],
                const SizedBox(height: 4),
                if (d.homework > 0)
                  row(Icons.home_work_outlined, "${d.homework} házi feladat"),
                if (d.unexcused > 0)
                  row(Icons.cancel_outlined,
                      "${d.unexcused} igazolatlan hiányzás",
                      color: cs.error),
                if (d.pending > 0)
                  row(Icons.hourglass_empty_rounded,
                      "${d.pending} igazolásra vár"),
                if (d.unreadMessages > 0)
                  row(Icons.mail_outline_rounded,
                      "${d.unreadMessages} olvasatlan üzenet"),
              ],
              if (!selected) ...[
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text("Megnyitás →",
                      style: TextStyle(
                          color: cs.primary, fontWeight: FontWeight.w700)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Közelgő": every child's exams and homework of the next two weeks in one
/// list, soonest first, each with the child's name.
class _UpcomingPanel extends StatelessWidget {
  const _UpcomingPanel({required this.accounts, required this.data});

  final List<User> accounts;
  final Map<String, ChildSummary> data;

  static String firstName(User u) {
    if (u.nickname.trim().isNotEmpty) return u.nickname.trim();
    final parts = u.name.trim().split(RegExp(r"\s+"));
    return parts.length > 1 ? parts[1] : parts.first;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rows = <(User, UpcomingItem)>[
      for (final u in accounts)
        for (final i in data[u.id]?.upcoming ?? const <UpcomingItem>[])
          (u, i),
    ]..sort((a, b) => a.$2.date.compareTo(b.$2.date));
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
            const Text("Közelgő",
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            Text("Dolgozatok és házik a következő két hétben", style: muted),
            const SizedBox(height: 8),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text("Nincs semmi a következő két hétben.",
                    style: muted),
              ),
            for (final (u, i) in rows.take(10))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  SizedBox(
                    width: 64,
                    child: Text(DateFormat("MMM d.", "hu").format(i.date),
                        style: muted),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: cs.secondaryContainer,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(firstName(u),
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
                                ? " – ${i.what.isNotEmpty ? i.what : "dolgozat"}"
                                : " – házi",
                            style: muted),
                      ]),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ]),
              ),
            if (rows.length > 10)
              Text("…és még ${rows.length - 10}", style: muted),
          ],
        ),
      ),
    );
  }
}
