import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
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
    show programsTitle;
import 'package:folio_kreta_api/providers/program_event_provider.dart';
import 'package:folio_kreta_api/providers/questionnaire_provider.dart';
import 'package:folio_kreta_api/providers/consulting_provider.dart';
import 'package:folio_mobile_ui/pages/school_info/class_master_sheet.dart';
import 'package:folio_mobile_ui/pages/school_info/questionnaires_page.dart';
import 'package:folio_mobile_ui/pages/school_info/school_info.i18n.dart'
    show questionnairesTitle, classMasterTitle;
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
                CupertinoPageRoute(
                  builder: (_) => const ProfileScreen(),
                ),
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
            const allPages = [
              "home",
              "grades",
              "timetable",
              "messages",
              "absences",
              "notes"
            ];
            final navbarOrder = settings.navbarOrder;
            final morePages =
                allPages.where((p) => !navbarOrder.contains(p)).toList();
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
                                    .push(CupertinoPageRoute(
                                        builder: (_) => _buildPage(page)));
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

          // Parents with two or more children: the overview of all of them
          if (ChildrenPage.shown(user)) ...[
            _WideTile(
              icon: Icons.family_restroom_rounded,
              title: "children".i18n,
              onTap: () {
                performHapticFeedback(settings.vibrate);
                Navigator.of(context).pop();
                Navigator.of(outsideContext, rootNavigator: true).push(
                  CupertinoPageRoute(builder: (_) => const ChildrenPage()),
                );
              },
            ),
          ],

          // Consultation hours (not a navbar page). Parents only: KRÉTA
          // answers permission_denied to student accounts. Only shown when
          // the school has announced some.
          if (user.user?.role == Role.parent &&
              Provider.of<ConsultingProvider>(context).hours.isNotEmpty)
            Padding(
                padding:
                    EdgeInsets.only(top: ChildrenPage.shown(user) ? 12.0 : 0),
                child: _WideTile(
                  icon: Icons.event_available_rounded,
                  title: consultingTitle,
                  onTap: () {
                    performHapticFeedback(settings.vibrate);
                    Navigator.of(context).pop();
                    Navigator.of(outsideContext, rootNavigator: true).push(
                      CupertinoPageRoute(
                          builder: (_) => const ConsultingPage()),
                    );
                  },
                )),

          // Homeroom teacher + PedTér questionnaires (when KRÉTA has them)
          Builder(builder: (context) {
            final info = Provider.of<SchoolInfoProvider>(context);
            final masters = info.classMasters;
            final open = info.open(DateTime.now()).length;
            return Column(children: [
              if (masters.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 12.0),
                  child: _WideTile(
                    icon: Icons.person_pin_rounded,
                    title:
                        "$classMasterTitle: ${masters.map((m) => m.name).join(", ")}",
                    onTap: () {
                      performHapticFeedback(settings.vibrate);
                      showClassMasterSheet(context, masters);
                    },
                  ),
                ),
              // Only while there is a questionnaire round, not just because
              // the school has the module.
              if (info.round?.items.isNotEmpty ?? false)
                Padding(
                  padding: const EdgeInsets.only(top: 12.0),
                  child: _WideTile(
                    icon: Icons.rate_review_rounded,
                    title: open > 0
                        ? "$questionnairesTitle · $open"
                        : questionnairesTitle,
                    onTap: () {
                      performHapticFeedback(settings.vibrate);
                      Navigator.of(context).pop();
                      Navigator.of(outsideContext, rootNavigator: true).push(
                        CupertinoPageRoute(
                            builder: (_) => const QuestionnairesPage()),
                      );
                    },
                  ),
                ),
            ]);
          }),

          // LÉP / NÉP programmes, only where the school uses them
          Builder(builder: (context) {
            final programs = Provider.of<ProgramEventProvider>(context);
            // Only when there are programmes, not just the module.
            if (programs.events.isEmpty) return const SizedBox.shrink();
            final pending = programs.pendingCount(DateTime.now());
            return Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: _WideTile(
                icon: Icons.theater_comedy_rounded,
                title:
                    pending > 0 ? "$programsTitle · $pending" : programsTitle,
                onTap: () {
                  performHapticFeedback(settings.vibrate);
                  Navigator.of(context).pop();
                  Navigator.of(outsideContext, rootNavigator: true).push(
                    CupertinoPageRoute(builder: (_) => const ProgramsPage()),
                  );
                },
              ),
            );
          }),

          const SizedBox(height: 12.0),

          // School year calendar (not a navbar page)
          _WideTile(
            icon: Icons.calendar_month_rounded,
            title: schoolCalendarTitle,
            onTap: () {
              performHapticFeedback(settings.vibrate);
              Navigator.of(context).pop();
              Navigator.of(outsideContext, rootNavigator: true).push(
                CupertinoPageRoute(builder: (_) => const SchoolCalendarPage()),
              );
            },
          ),

          const SizedBox(height: 12.0),

          // Settings button
          _WideTile(
            icon: Icons.settings_rounded,
            title: "settings".i18n,
            onTap: () {
              performHapticFeedback(settings.vibrate);
              Navigator.of(context).pop();
              Navigator.of(outsideContext, rootNavigator: true).push(
                CupertinoPageRoute(
                    builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
      ),
    );
  }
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

class _WideTile extends StatelessWidget {
  const _WideTile(
      {required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(22.0),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 18.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10.0),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(14.0),
              ),
              child: Icon(icon,
                  size: 22.0, color: colorScheme.onSecondaryContainer),
            ),
            const SizedBox(width: 16.0),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: 16.0,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_right_rounded,
              color: colorScheme.onSurfaceVariant,
              size: 20.0,
            ),
          ],
        ),
      ),
    );
  }
}
