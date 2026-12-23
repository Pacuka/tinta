import 'dart:async';

import 'package:folio_mobile_ui/screens/navigation/large_layout.dart';
import 'package:folio/utils/presentation.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:folio_mobile_ui/pages/records/certificates_page.dart';
import 'package:folio_mobile_ui/pages/records/kreta_notes_page.dart';
import 'package:folio_mobile_ui/pages/records/records.i18n.dart'
    show recordsText;
import 'package:folio_mobile_ui/common/haptic.dart';
import 'package:provider/provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/models/user.dart';
import 'package:folio/models/settings.dart';
import 'package:folio_mobile_ui/common/bottom_sheet_menu/rounded_bottom_sheet.dart';
import 'package:folio_mobile_ui/common/profile_image/profile_image.dart';
import 'package:folio_mobile_ui/common/screens.i18n.dart';
import 'package:folio_mobile_ui/pages/absences/absences_page.dart';
import 'package:folio_mobile_ui/pages/consulting/consulting_page.dart';
import 'package:folio_mobile_ui/pages/school_calendar/school_calendar_page.dart';
import 'package:folio_mobile_ui/pages/programs/programs_page.dart';
import 'package:folio_mobile_ui/pages/children/children_page.dart';
import 'package:folio_mobile_ui/pages/programs/programs.i18n.dart'
    show programsShortTitle;
import 'package:folio_kreta_api/providers/program_event_provider.dart';
import 'package:folio_kreta_api/providers/questionnaire_provider.dart';
import 'package:folio_kreta_api/providers/consulting_provider.dart';
import 'package:folio_mobile_ui/pages/school_info/class_master_sheet.dart';
import 'package:folio_mobile_ui/pages/school_info/questionnaires_page.dart';
import 'package:folio_mobile_ui/pages/school_info/school_info.i18n.dart'
    show questionnairesShortTitle, classMasterTitle;
import 'package:folio_mobile_ui/pages/school_calendar/school_calendar.i18n.dart'
    show schoolCalendarTitle;
import 'package:folio_mobile_ui/pages/consulting/consulting.i18n.dart'
    show consultingTitle;
import 'package:folio_mobile_ui/pages/messages/messages_page.dart';
import 'package:folio_mobile_ui/pages/notes/notes_page.dart';
import 'package:folio_mobile_ui/screens/navigation/navigation_screen.dart';
import 'package:folio_mobile_ui/screens/settings/profile_screen.dart';
import 'package:folio_mobile_ui/screens/settings/settings_screen.dart';

class MoreMenu extends StatelessWidget {
  const MoreMenu({super.key, required this.outsideContext});

  final BuildContext outsideContext;

  static void show(BuildContext context) {
    showRoundedModalBottomSheet(
      context,
      showHandle: true,
      child: MoreMenu(outsideContext: context),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<UserProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);
    final colorScheme = Theme.of(context).colorScheme;

    final firstName = settings.presentationMode
        ? "János"
        : (() {
            final parts = user.displayName?.split(" ") ?? ["?"];
            return parts.length > 1 ? parts[1] : parts[0];
          })();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 20.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Profile hero card with gradient
          GestureDetector(
            onTap: () {
              performHapticFeedback(settings.vibrate);
              Navigator.of(context).pop();
              Navigator.of(outsideContext, rootNavigator: true).push(
                moreMenuRoute(const ProfileScreen()),
              );
            },
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colorScheme.primaryContainer,
                    colorScheme.secondaryContainer,
                  ],
                ),
                borderRadius: BorderRadius.circular(28.0),
              ),
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  ProfileImage(
                    heroTag: "profile-more",
                    name: firstName,
                    backgroundColor: colorScheme.primary.withValues(alpha: 0.2),
                    badge: false,
                    role: user.role,
                    profilePictureString: user.picture,
                    gradeStreak: (user.gradeStreak ?? 0) > 1,
                    radius: 28.0,
                  ),
                  const SizedBox(width: 16.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          settings.presentationMode
                              ? "Teszt János"
                              : (user.displayName ?? ""),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: colorScheme.onPrimaryContainer,
                            fontSize: 18.0,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          "profile".i18n,
                          style: TextStyle(
                            color: colorScheme.onPrimaryContainer
                                .withValues(alpha: 0.65),
                            fontSize: 13.0,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.keyboard_arrow_right_rounded,
                    color:
                        colorScheme.onPrimaryContainer.withValues(alpha: 0.5),
                    size: 20.0,
                  ),
                ],
              ),
            ),
          ),

          // Action cards: all pages NOT in the navbar
          Builder(builder: (context) {
            final navbarOrder = settings.navbarOrder;
            final morePages =
                _allPages.where((p) => !navbarOrder.contains(p)).toList();
            if (morePages.isEmpty) return const SizedBox.shrink();

            // Split into rows of max 3
            final rows = <List<String>>[];
            for (var i = 0; i < morePages.length; i += 3) {
              rows.add(morePages.sublist(
                  i, i + 3 > morePages.length ? morePages.length : i + 3));
            }

            return Column(
              children: rows.map((rowPages) {
                return Padding(
                  padding: const EdgeInsets.only(top: 12.0),
                  child: Row(
                    children: rowPages.asMap().entries.expand((entry) {
                      final i = entry.key;
                      final page = entry.value;
                      return [
                        if (i > 0) const SizedBox(width: 10.0),
                        Expanded(
                          child: _ActionCard(
                            icon: _pageIcon(page),
                            title: page.i18n,
                            color: _pageColor(page, colorScheme),
                            iconColor: _pageIconColor(page, colorScheme),
                            onTap: () {
                              performHapticFeedback(settings.vibrate);
                              Navigator.of(context).pop();
                              if (page == "home" ||
                                  page == "grades" ||
                                  page == "timetable") {
                                NavigationScreen.of(outsideContext)
                                    ?.navigateToPage(page);
                              } else {
                                Navigator.of(outsideContext,
                                        rootNavigator: true)
                                    .push(moreMenuRoute(_buildPage(page)));
                              }
                            },
                          ),
                        ),
                      ];
                    }).toList(),
                  ),
                );
              }).toList(),
            );
          }),

          const SizedBox(height: 12.0),

          // Android 16 quick-settings style: long titles get a full row,
          // the rest are half tiles side by side.
          Builder(builder: (context) {
            final tiles = [
              for (final e in moreMenuEntries(context))
                _MenuTile(
                  id: e.id,
                  e.icon,
                  e.fullTitle ?? e.title,
                  () {
                    performHapticFeedback(settings.vibrate);
                    final page = e.page;
                    if (page == null) {
                      e.open!(context);
                      return;
                    }
                    Navigator.of(context).pop();
                    Navigator.of(outsideContext, rootNavigator: true)
                        .push(moreMenuRoute(page));
                  },
                  wide: e.fullTitle != null,
                  badge: e.badge,
                ),
            ];

            // Pair the half tiles; a half tile left alone fills its row.
            final rows = <List<_MenuTile>>[];
            final half = <_MenuTile>[];
            void flush() {
              if (half.isNotEmpty) rows.add(List.of(half));
              half.clear();
            }

            for (final t in tiles) {
              if (t.wide) {
                flush();
                rows.add([t]);
              } else {
                half.add(t);
                if (half.length == 2) flush();
              }
            }
            flush();

            return Column(children: [
              for (final r in rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10.0),
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (int i = 0; i < r.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10.0),
                          Expanded(child: _QsTile(tile: r[i])),
                        ],
                      ],
                    ),
                  ),
                ),
            ]);
          }),
        ],
      ),
    );
  }
}

/// One entry of the "Több" menu, shared with the tablet's sidebar.
class MoreEntry {
  const MoreEntry(this.id, this.icon, this.title,
      {this.page, this.open, this.fullTitle, this.badge = 0});

  /// Stable key for the user's order / hidden list ([MoreTilesConfig]).
  final String id;
  final IconData icon;
  final String title;

  /// The page it opens, or [open] for the ones that show a sheet.
  final Widget? page;
  final void Function(BuildContext context)? open;

  /// Longer text for a full-width tile.
  final String? fullTitle;
  final int badge;
}

/// Pages that are not in the user's bottom bar.
List<MoreEntry> moreMenuPages(BuildContext context) {
  final order = Provider.of<SettingsProvider>(context).navbarOrder;
  return [
    for (final p in _allPages)
      if (!order.contains(p))
        MoreEntry(p, _pageIcon(p), p.i18n,
            page: _mainPages.contains(p) ? null : _buildPage(p)),
  ];
}

const _allPages = [
  "home",
  "grades",
  "timetable",
  "messages",
  "absences",
  "notes"
];
const _mainPages = ["home", "grades", "timetable"];

/// The other entries, in the user's order, without the ones they hid
/// (Beállítások › Menüsor).
List<MoreEntry> moreMenuEntries(BuildContext context) {
  final user = Provider.of<UserProvider>(context);
  final info = Provider.of<SchoolInfoProvider>(context);
  final programs = Provider.of<ProgramEventProvider>(context);
  final masters = info.classMasters;
  final all = <MoreEntry>[
    // Parents with two or more children: overview of all of them
    if (ChildrenPage.shown(user))
      MoreEntry("children", Icons.family_restroom_rounded, "children".i18n,
          page: const ChildrenPage()),
    // Parents only (KRÉTA denies students), when there are some
    if (user.user?.role == Role.parent &&
        Provider.of<ConsultingProvider>(context).hours.isNotEmpty)
      MoreEntry("consulting", Icons.event_available_rounded, consultingTitle,
          page: const ConsultingPage()),
    if (masters.isNotEmpty)
      MoreEntry(
        "class_master",
        Icons.person_pin_rounded,
        classMasterTitle,
        fullTitle:
            "$classMasterTitle: ${Presentation.on ? Presentation.teacherPlaceholder : masters.map((m) => m.name).join(", ")}",
        open: (context) => showClassMasterSheet(context, masters),
      ),
    // Only while there is a questionnaire round
    if (info.round?.items.isNotEmpty ?? false)
      MoreEntry("questionnaires", Icons.rate_review_rounded,
          questionnairesShortTitle,
          page: const QuestionnairesPage(),
          badge: info.open(DateTime.now()).length),
    // LÉP / NÉP, only when there are programmes
    if (programs.events.isNotEmpty)
      MoreEntry("programs", Icons.theater_comedy_rounded, programsShortTitle,
          page: const ProgramsPage(),
          badge: programs.pendingCount(DateTime.now())),
    // KRÉTA notes (szaktanári, intők…), only when there are some
    if (KretaNotesPage.shown(context))
      MoreEntry("kreta_notes", Icons.sticky_note_2_rounded,
          recordsText("kreta_notes"),
          page: const KretaNotesPage()),
    // Half-year / final grades, once the school has given any
    if (CertificatesPage.shown(context))
      MoreEntry("certificates", Icons.workspace_premium_rounded,
          recordsText("certificates_short"),
          page: const CertificatesPage()),
    MoreEntry("school_calendar", Icons.calendar_month_rounded,
        schoolCalendarTitle,
        page: const SchoolCalendarPage()),
    MoreEntry("settings", Icons.settings_rounded, "settings".i18n,
        page: const SettingsScreen()),
  ];
  final cfg = Provider.of<SettingsProvider>(context).moreTiles;
  final byId = {for (final e in all) e.id: e};
  return [
    for (final id in cfg.sort(byId.keys.toList()))
      if (!cfg.isHidden(id)) byId[id]!,
  ];
}

IconData _pageIcon(String page) {
  switch (page) {
    case "home":
      return Icons.today_rounded;
    case "grades":
      return Icons.school_rounded;
    case "timetable":
      return Icons.calendar_today_rounded;
    case "messages":
      return Icons.chat_bubble_outline_rounded;
    case "absences":
      return Icons.person_off_rounded;
    case "notes":
      return Icons.menu_book_rounded;
    default:
      return Icons.circle_outlined;
  }
}

Color _pageColor(String page, ColorScheme colorScheme) {
  switch (page) {
    case "home":
      return colorScheme.primaryContainer;
    case "grades":
      return colorScheme.secondaryContainer;
    case "timetable":
      return colorScheme.tertiaryContainer;
    case "messages":
      return colorScheme.secondaryContainer;
    case "absences":
      return colorScheme.tertiaryContainer;
    case "notes":
      return colorScheme.primaryContainer;
    default:
      return colorScheme.surfaceContainerHigh;
  }
}

Color _pageIconColor(String page, ColorScheme colorScheme) {
  switch (page) {
    case "home":
      return colorScheme.onPrimaryContainer;
    case "grades":
      return colorScheme.onSecondaryContainer;
    case "timetable":
      return colorScheme.onTertiaryContainer;
    case "messages":
      return colorScheme.onSecondaryContainer;
    case "absences":
      return colorScheme.onTertiaryContainer;
    case "notes":
      return colorScheme.onPrimaryContainer;
    default:
      return colorScheme.onSurface;
  }
}

Widget _buildPage(String page) {
  switch (page) {
    case "messages":
      return const MessagesPage();
    case "absences":
      return const AbsencesPage();
    case "notes":
      return const NotesPage();
    default:
      return const MessagesPage();
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.iconColor,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 90.0,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(22.0),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28.0, color: iconColor),
            const SizedBox(height: 8.0),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: iconColor,
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MenuTile {
  const _MenuTile(this.icon, this.title, this.onTap,
      {required this.id, this.wide = false, this.badge = 0});

  /// Stable key for the user's order / hidden list ([MoreTilesConfig]).
  final String id;

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool wide;
  final int badge;
}

/// A menu tile in the old style (rounded card, icon in a rounded square),
/// small enough for two side by side.
class _QsTile extends StatelessWidget {
  const _QsTile({required this.tile});

  final _MenuTile tile;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    // Flutter breaks at a soft hyphen but draws no hyphen, so a narrow tile
    // gets a real one.
    final name = tile.title.replaceAll("\u00AD", "");
    final shownName =
        tile.wide ? name : tile.title.replaceAll("\u00AD", "-\n");
    return Semantics(
      button: true,
      label: tile.badge > 0 ? "$name · ${tile.badge}" : name,
      excludeSemantics: true,
      child: Material(
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20.0),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: tile.onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(children: [
              // the count sits on the icon, so the label keeps its room
              Stack(clipBehavior: Clip.none, children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: cs.secondaryContainer,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Icon(tile.icon,
                      size: 22.0, color: cs.onSecondaryContainer),
                ),
                if (tile.badge > 0)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      constraints:
                          const BoxConstraints(minWidth: 20, minHeight: 20),
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: cs.primary,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: cs.surfaceContainerHigh, width: 2),
                      ),
                      child: Text("${tile.badge}",
                          style: TextStyle(
                              color: cs.onPrimary,
                              fontSize: 11,
                              fontWeight: FontWeight.w800)),
                    ),
                  ),
              ]),
              const SizedBox(width: 12.0),
              Expanded(
                child: Text(
                  shownName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: cs.onSurface,
                    fontSize: 15.0,
                    fontWeight: FontWeight.w600,
                    height: 1.2,
                  ),
                ),
              ),
              if (tile.wide)
                Icon(Icons.keyboard_arrow_right_rounded,
                    color: cs.onSurfaceVariant, size: 20.0),
            ]),
          ),
        ),
      ),
    );
  }
}

/// Pages opened from Több. On iPhone the menu bar is Apple's own native
/// bar; under a normal (opaque) page Flutter drops it from the screen, and
/// after going back it took about a second to show up again. Here the page
/// below stays drawn, so the bar is simply still there on return.
///
/// Going back, the bar does not just appear under the leaving page: it
/// slides up from the bottom ([MoreMenuBar]). Except Apple's native bar,
/// which is just there under the leaving page, as in Apple's own apps.
Route<T> moreMenuRoute<T>(Widget page) =>
    defaultTargetPlatform == TargetPlatform.iOS
        ? _KeepBarPageRoute<T>(
            // solid base: some pages paint a see-through background
            builder: (context) => ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: PhoneColumn(child: page)))
        : _MoreMenuPageRoute<T>(
            builder: (_) => PhoneColumn(child: page));

class _KeepBarPageRoute<T> extends _MoreMenuPageRoute<T> {
  _KeepBarPageRoute({required super.builder});

  @override
  bool get opaque => false;
}

class _MoreMenuPageRoute<T> extends CupertinoPageRoute<T> {
  _MoreMenuPageRoute({required super.builder});

  bool _counted = false;

  @override
  TickerFuture didPush() {
    final future = super.didPush();
    // hidden once the page fully covers the bar, so nobody sees it go
    future.whenCompleteOrCancel(() {
      if (!_counted && isActive) {
        _counted = true;
        MoreMenuBar._cover();
      }
    });
    return future;
  }

  @override
  bool didPop(T? result) {
    // false: only a local history entry (e.g. a sheet) closed, the page stays
    final popped = super.didPop(result);
    if (popped) _release();
    return popped;
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  void _release() {
    if (!_counted) return;
    _counted = false;
    MoreMenuBar._uncover();
  }
}

/// Whether a Több page covers the bottom menu bar. The bar hides under it
/// and slides back up when the last one is left.
class MoreMenuBar {
  MoreMenuBar._();

  static int _covered = 0;
  static final ValueNotifier<bool> hidden = ValueNotifier(false);

  static void _cover() {
    _covered++;
    hidden.value = true;
  }

  static void _uncover() {
    if (_covered > 0) _covered--;
    // may come from a route's dispose, while the tree is locked: the bar
    // rebuilds just after
    scheduleMicrotask(() => hidden.value = _covered > 0);
  }
}
