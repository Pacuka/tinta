// ignore_for_file: deprecated_member_use

import 'package:folio_mobile_ui/pages/home/large_side_column.dart';
import 'package:folio/helpers/family_accounts.dart';
import 'package:folio_mobile_ui/screens/settings/profile_screen.dart';
import 'package:folio_mobile_ui/common/haptic.dart';
import 'package:folio/helpers/auto_backup.dart';
import 'package:folio_mobile_ui/screens/settings/backup_actions.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio_mobile_ui/screens/onboarding/live_tour.dart';
import 'package:folio_mobile_ui/common/tinta_confirm.dart';
import 'package:folio_mobile_ui/screens/onboarding/onboarding_screen.i18n.dart';
import 'package:flutter_svg/svg.dart';
import 'package:folio/api/providers/update_provider.dart';
import 'package:folio/helpers/quick_actions.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/observer.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:folio_mobile_ui/common/profile_image/profile_image.dart';
import 'package:folio_mobile_ui/common/system_chrome.dart';
import 'package:folio_mobile_ui/screens/navigation/large_layout.dart';
import 'package:folio_mobile_ui/screens/navigation/more_menu.dart';
import 'package:folio_mobile_ui/screens/navigation/nabar.dart';
import 'package:folio_mobile_ui/screens/navigation/navbar_item.dart';
import 'package:folio_mobile_ui/screens/navigation/navigation_route.dart';
import 'package:folio_mobile_ui/screens/navigation/navigation_route_handler.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/models/week.dart';
import 'package:folio_mobile_ui/common/widgets/lesson/lesson_viewable.dart';
import 'package:folio_mobile_ui/pages/timetable/timetable_page.dart';
import 'package:folio_mobile_ui/screens/navigation/notification_open.dart';
import 'package:folio_mobile_ui/screens/navigation/status_bar.dart';
import 'package:folio_mobile_ui/screens/news/news_view.dart';
import 'package:folio_mobile_ui/screens/settings/live_activity_consent_dialog.dart';
import 'package:folio_mobile_ui/common/widgets/update/update_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:cupertino_native_better/cupertino_native_better.dart';
import 'package:flutter/material.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio_mobile_ui/common/glass_backdrop.dart';
import 'package:flutter/services.dart';
import 'package:folio/helpers/app_icon_service.dart';
import 'package:folio_kreta_api/providers/school_calendar_provider.dart';
import 'package:provider/provider.dart';
import 'package:folio_mobile_ui/common/screens.i18n.dart';
import 'package:folio/api/providers/news_provider.dart';
import 'package:folio/api/providers/sync.dart';
import 'package:folio/helpers/update_notifier.dart';
import 'package:folio_mobile_ui/common/account_switch.dart';
import 'package:folio/helpers/home_widget_helper.dart';
import 'package:background_fetch/background_fetch.dart';
import 'package:folio/providers/goal_provider.dart';
import 'package:folio_mobile_ui/pages/grades/goal_planner/goal_complete_modal.dart';

import 'dart:io' show Platform;

class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key});

  static NavigationScreenState? of(BuildContext context) =>
      context.findAncestorStateOfType<NavigationScreenState>();

  /// Set by the visible tab page to handle back itself (e.g. subject detail
  /// -> subject list) before the navbar falls back to the home tab.
  static Future<bool> Function()? tabBackHandler;

  @override
  NavigationScreenState createState() => NavigationScreenState();
}

class NavigationScreenState extends State<NavigationScreen>
    with WidgetsBindingObserver {
  final ValueNotifier<bool> _navCompact = ValueNotifier(false);

  double _scrollRun = 0; // distance scrolled in the current direction

  bool _onPageScroll(ScrollUpdateNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    // Only the finger counts: after a fling the momentum and the bounce at
    // the ends made the bar grow and shrink again while slowing down.
    if (n.dragDetails == null) return false;
    if (n.metrics.pixels > n.metrics.maxScrollExtent) return false;
    final d = n.scrollDelta ?? 0;
    if (n.metrics.pixels <= 40) {
      _scrollRun = 0;
      _navCompact.value = false;
      return false;
    }
    // a direction change starts a new run
    if ((d > 0) != (_scrollRun > 0)) _scrollRun = 0;
    _scrollRun += d;
    if (_scrollRun > 24) _navCompact.value = true;
    if (_scrollRun < -24) _navCompact.value = false;
    return false;
  }

  late NavigationRoute selected;
  List<String> initializers = [];
  // Own key per screen: a shared (singleton) key broke the second
  // NavigationScreen that appears while adding an account.
  final _navigatorState = GlobalKey<NavigatorState>();

  late SettingsProvider settings;
  late NewsProvider newsProvider;
  late GoalProvider goalProvider;
  late UpdateProvider updateProvider;
  late GradeProvider gradeProvicer;

  NavigatorState? get navigator => _navigatorState.currentState;

  void customRoute(Route route) {
    if (_sidePage == null) {
      navigator?.pushReplacement(route);
    } else {
      setState(() => _sidePage = null);
      navigator?.pushAndRemoveUntil(route, (_) => false);
    }
  }

  /// Tablet: the "Több" page open beside the sidebar, on top of the main one.
  String? _sidePage;

  void _openSidePage(MoreEntry entry) {
    if (entry.id == _sidePage) return;
    performHapticFeedback(settings.vibrate);
    final page = entry.page;
    if (page == null) {
      if (entry.open != null) {
        entry.open!(context);
      } else {
        navigateToPage(entry.id); // a main page not in the bottom bar
      }
      return;
    }
    // Settings signs accounts in and out through the root navigator.
    if (entry.id == "settings") {
      Navigator.of(context, rootNavigator: true).push(moreMenuRoute(page));
      return;
    }
    final route = navigationPageRoute((_) => PhoneColumn(child: page));
    setState(() => _sidePage = entry.id);
    route.popped.then((_) {
      if (mounted && _sidePage == entry.id) setState(() => _sidePage = null);
    });
    navigator?.pushAndRemoveUntil(route, (r) => r.isFirst);
  }

  /// Shows the selected main page, in place of the one shown so far.
  void _showSelected() {
    if (_sidePage == null) {
      navigator?.pushReplacementNamed(selected.name);
    } else {
      _sidePage = null;
      navigator?.pushNamedAndRemoveUntil(selected.name, (_) => false);
    }
  }

  bool init(String id) {
    if (initializers.contains(id)) return false;

    initializers.add(id);

    return true;
  }

  // Platform messages are asynchronous, so we initialize in an async method.
  Future<void> initPlatformState() async {
    // Configure BackgroundFetch.
    int status = await BackgroundFetch.configure(
      BackgroundFetchConfig(
        minimumFetchInterval: 15,
        stopOnTerminate: false,
        enableHeadless: true,
        requiresBatteryNotLow: false,
        requiresCharging: false,
        requiresStorageNotLow: false,
        requiresDeviceIdle: false,
        requiredNetworkType: NetworkType.ANY,
      ),
      (String taskId) async {
        // <-- Event handler
        // This is the fetch-event callback.
        if (kDebugMode) {
          print("[BackgroundFetch] Event received $taskId");
        }

        // IMPORTANT:  You must signal completion of your task or the OS can punish your app
        // for taking too long in the background.
        BackgroundFetch.finish(taskId);
      },
      (String taskId) async {
        // <-- Task timeout handler.
        // This task has exceeded its allowed running-time.  You must stop what you're doing and immediately .finish(taskId)
        if (kDebugMode) {
          print("[BackgroundFetch] TASK TIMEOUT taskId: $taskId");
        }
        BackgroundFetch.finish(taskId);
      },
    );
    if (kDebugMode) {
      print('[BackgroundFetch] configure success: $status');
    }

    // If the widget was removed from the tree while the asynchronous platform
    // message was in flight, we want to discard the reply rather than calling
    // setState to update our non-existent appearance.
    if (!mounted) return;
  }

  @override
  void initState() {
    super.initState();

    settings = Provider.of<SettingsProvider>(context, listen: false);
    final navbarOrder = _navOrder();
    selected = NavigationRoute(pageMap: navbarOrder);
    // Find start page in navbar order, default to 0
    int startIndex = navbarOrder.indexOf(settings.startPage.name);
    if (startIndex < 0) startIndex = 0;
    selected.index = startIndex;

    // add brightness observer
    WidgetsBinding.instance.addObserver(this);

    // set client User-Agent
    Provider.of<KretaClient>(context, listen: false).userAgent =
        settings.config.userAgent;

    // get news
    newsProvider = Provider.of<NewsProvider>(context, listen: false);
    newsProvider.restore().then((value) => newsProvider.fetch());

    // init grade provider (for goals)
    gradeProvicer = Provider.of<GradeProvider>(context, listen: false);

    // get goals
    goalProvider = Provider.of<GoalProvider>(context, listen: false);
    goalProvider.fetchDone(gradeProvider: gradeProvicer);

    // get releases
    updateProvider = Provider.of<UpdateProvider>(context, listen: false);
    updateProvider.fetch().then((_) {
      if (updateProvider.available && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          UpdateDialog.show(context, updateProvider.update!);
        });
      }
    });

    // Local notifications need the Android 13+ permission.
    // (Not in the demo: nothing to notify about there.)
    if (settings.notificationsEnabled &&
        !Provider.of<UserProvider>(context, listen: false).isDemo) {
      UpdateNotifier.requestPermission();
    }

    // A tapped notification opens what it is about.
    UpdateNotifier.tapped.addListener(_onNotificationTap);
    UpdateNotifier.checkLaunchTap();
    HomeWidgetHelper.listenTaps();

    // initial sync
    _lastSync = DateTime.now();
    syncAll(context);
    setupQuickActions();

    // The live tour switches pages as it goes.
    LiveTour.step.addListener(_onTourStep);

    // First start: the live tour (unless one is already running); the iOS Live Activity consent comes
    // after it closes.
    // Not on the demo account (10 taps / Bemutató mód): the tour only
    // starts there from the "Nézd meg bejelentkezés nélkül" button.
    final showTour =
        LiveTour.step.value == null &&
        !Provider.of<UserProvider>(context, listen: false).isDemo &&
        settings.unseenNewFeatures.contains(onboardingFeatureKey);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (showTour) {
        _firstStart();
      } else if (LiveTour.step.value != null) {
        _onTourStep();
      } else {
        _maybeConsent();
      }
    });
  }

  /// First start after login. iPhone after a reinstall: offer the automatic
  /// backup first (restoring restarts the app, no tour then); otherwise the
  /// tour question.
  Future<void> _firstStart() async {
    AutoBackup.hold = true;
    final bool restored;
    try {
      restored = await offerAutoBackupRestore(
        context,
        beforeRestore: () => LiveTour.markSeen(settings),
      );
    } finally {
      AutoBackup.hold = false;
    }
    if (!restored && mounted) _askTour();
  }

  /// First start after login: ask before the tour (skippable for good).
  Future<void> _askTour() async {
    final yes = await showTintaConfirm(
      context,
      title: "tour_ask_title".obI18n,
      message: "tour_ask_body".obI18n,
      confirmLabel: "tour_ask_yes".obI18n,
      cancelLabel: "tour_ask_no".obI18n,
      fallback: (c) => AlertDialog(
        title: Text("tour_ask_title".obI18n),
        content: Text("tour_ask_body".obI18n),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text("tour_ask_no".obI18n),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text("tour_ask_yes".obI18n),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (yes) {
      LiveTour.start();
    } else {
      LiveTour.markSeen(settings);
      _maybeConsent();
    }
  }

  void _maybeConsent() {
    if (Platform.isIOS &&
        settings.unseenNewFeatures.contains('live_activity_consent')) {
      LiveActivityConsentDialog.show(context);
    }
  }

  void _onTourStep() {
    final i = LiveTour.step.value;
    if (i == null || !mounted) return;
    final page = LiveTour.steps[i].page;
    if (_navOrder().contains(page) && selected.name != page) {
      navigateToPage(page);
    }
  }

  /// Skip or the last step: demo → back to the login, else stay here.
  Future<void> _closeTour() async {
    final wasDemo = LiveTour.demo;
    LiveTour.stop();
    LiveTour.markSeen(settings);
    if (!wasDemo) {
      _maybeConsent();
      return;
    }
    LiveTour.demo = false;
    final user = Provider.of<UserProvider>(context, listen: false);
    final demoId = user.id;
    if (demoId != null && user.isDemo) user.removeUser(demoId);
    if (user.getUsers().isNotEmpty) {
      await switchToAccount(context, user.getUsers().first);
      if (mounted) Navigator.of(context).pushNamed("login_back");
    } else {
      Navigator.of(context).pushNamedAndRemoveUntil("login", (_) => false);
    }
  }

  final _navObserver = CNTabBarRouteObserver();

  @override
  void dispose() {
    // not now: the tree is locked during dispose
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => sidebarShown.value = false,
    );
    LiveTour.step.removeListener(_onTourStep);
    _navCompact.dispose();
    UpdateNotifier.tapped.removeListener(_onNotificationTap);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _onNotificationTap() {
    final payload = UpdateNotifier.tapped.value;
    if (payload == null) return;
    UpdateNotifier.tapped.value = null;
    // several accounts: the notification may be about another child
    final (accountId, target) = splitAccount(payload);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final users = Provider.of<UserProvider>(context, listen: false);
      final account = users
          .getUsers()
          .where((u) => u.id == accountId)
          .firstOrNull;
      if (account != null && account.id != users.id) {
        await switchToAccount(context, account);
        if (!mounted) return;
      }
      openFromNotification(
        context,
        target,
        setPage: navigateToPage,
        openLesson: _openLesson,
      );
    });
  }

  DateTime _lastSync = DateTime.now();

  // Android keeps the app alive in the background for days; without this the
  // data would only refresh on a cold start or a manual pull-to-refresh.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // ünnepi ikon: csak háttérben váltunk (lásd AppIconService)
    // Switching the icon closes the app's task on Android: not while the
    // first start waits for the backup file picker (it would close it too).
    if (state == AppLifecycleState.paused && !AutoBackup.hold) {
      AppIconService.apply(
        days: Provider.of<SchoolCalendarProvider>(context, listen: false).days,
        // az összes belépett fiók (szülőnél: gyerek) születésnapja
        birthdays: Provider.of<UserProvider>(
          context,
          listen: false,
        ).getUsers().map((u) => u.student.birth),
      );
      // Bemutató mód is for showing the app to someone right now; leaving
      // the app ends it (nobody needs it on for days).
      if (settings.presentationMode) settings.update(presentationMode: false);
      // Automatic settings backup (on the phone only, see AutoBackup).
      AutoBackup.save(
        Provider.of<DatabaseProvider>(context, listen: false),
        settings,
        Provider.of<UserProvider>(context, listen: false).user,
      );
    }
    if (state == AppLifecycleState.resumed &&
        DateTime.now().difference(_lastSync) > const Duration(minutes: 5)) {
      _lastSync = DateTime.now();
      syncAll(context);
    }
  }

  @override
  void didChangePlatformBrightness() {
    if (settings.theme == ThemeMode.system) {
      Brightness? brightness =
          WidgetsBinding.instance.window.platformBrightness;
      Provider.of<ThemeModeObserver>(context, listen: false).changeTheme(
        brightness == Brightness.light ? ThemeMode.light : ThemeMode.dark,
      );
    }
    super.didChangePlatformBrightness();
  }

  void setPage(String page) => setState(() => selected.name = page);

  /// Timetable on the lesson's day, with the lesson's popup on top.
  void _openLesson(Lesson lesson) {
    customRoute(
      navigationPageRoute(
        (context) => TimetablePage(
          initialDay: lesson.date,
          initialWeek: Week.fromDate(lesson.date),
        ),
      ),
    );
    setPage("timetable");
    TimetableLessonPopup.show(context: context, lesson: lesson);
  }

  void navigateToPage(String page) {
    setState(() => selected.name = page);
    _showSelected();
  }

  @override
  Widget build(BuildContext context) {
    setSystemChrome(context);
    settings = Provider.of<SettingsProvider>(context);
    newsProvider = Provider.of<NewsProvider>(context);
    goalProvider = Provider.of<GoalProvider>(context);
    final user = Provider.of<UserProvider>(context);

    // Sync selected route with current navbar order
    final navbarOrder = _navOrder();
    selected.updatePageMap(navbarOrder);
    final navUpdateProvider = Provider.of<UpdateProvider>(context);
    final navNameParts = user.displayName?.split(" ") ?? ["?"];
    final navFirstName = settings.presentationMode
        ? "János"
        : (navNameParts.length > 1 ? navNameParts[1] : navNameParts[0]);

    // show news and complete goals
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The provider already checked platform, version and "seen".
      final news = newsProvider.pending;
      if (news != null) {
        newsProvider.lock();
        NewsView.show(news, context: context, force: true);
      }

      if (goalProvider.hasDoneGoals) {
        GoalCompleteModal.show(goalProvider.doneSubject!, context: context);
        goalProvider.lock();
      }
    });

    handleQuickActions(context, (page) {
      setPage(page);
      _navigatorState.currentState?.pushReplacementNamed(page);
    });

    final navItems = [
      for (final page in navbarOrder)
        _buildNavItem(
          context,
          page: page,
          navFirstName: navFirstName,
          navUpdateProvider: navUpdateProvider,
          user: user,
        ),
    ];
    final moreItem = NavItem(
      sfSymbol: 'person.crop.circle',
      title: "more".i18n,
      // several accounts: the picture is in the home header
      // (swipe to switch), so here a plain menu icon
      icon: user.getUsers().length > 1
          ? Badge(
              isLabelVisible: navUpdateProvider.available,
              smallSize: 8,
              child: Icon(
                Icons.menu_rounded,
                color: Theme.of(context).colorScheme.secondary,
                size: 24,
              ),
            )
          : ProfileImage(
              name: navFirstName,
              backgroundColor: Theme.of(context).colorScheme.tertiary,
              badge: navUpdateProvider.available,
              role: user.role,
              profilePictureString: user.picture,
              gradeStreak: (user.gradeStreak ?? 0) > 1,
              radius: 14.0,
            ),
      activeIcon: user.getUsers().length > 1
          ? Badge(
              isLabelVisible: navUpdateProvider.available,
              smallSize: 8,
              child: Icon(
                Icons.menu_rounded,
                color: Theme.of(context).colorScheme.secondary,
                size: 24,
              ),
            )
          : ProfileImage(
              name: navFirstName,
              backgroundColor: Theme.of(context).colorScheme.tertiary,
              badge: navUpdateProvider.available,
              role: user.role,
              profilePictureString: user.picture,
              gradeStreak: (user.gradeStreak ?? 0) > 1,
              radius: 14.0,
            ),
    );
    final avatar = ProfileImage(
      name: navFirstName,
      backgroundColor: Theme.of(context).colorScheme.tertiary,
      badge: navUpdateProvider.available,
      role: user.role,
      profilePictureString: user.picture,
      gradeStreak: (user.gradeStreak ?? 0) > 1,
      radius: 14.0,
    );
    final profileItem = NavItem(
      title: settings.presentationMode
          ? "Teszt János"
          : user.user == null
          ? "profile".i18n
          : withHint(user.displayName!, user.user!, user.getUsers()),
      icon: avatar,
      activeIcon: avatar,
    );
    final sidebar = useSidebar(context);
    if (sidebar) {
      // the logo in the sidebar is the icon the user chose
      AppIconService.refreshShown(
        days: Provider.of<SchoolCalendarProvider>(context, listen: false).days,
        birthdays: user.getUsers().map((u) => u.student.birth).toList(),
      );
    }
    // off while a full page (settings) covers this screen: TickerMode is
    // false for routes under an opaque one, but not under a sheet/dialog
    _syncSidebarShown(sidebar && TickerMode.valuesOf(context).enabled);

    return WillPopScope(
      onWillPop: () async {
        if (_sidePage == null &&
            (await NavigationScreen.tabBackHandler?.call() ?? false)) {
          return false;
        }

        if (_navigatorState.currentState?.canPop() ?? false) {
          _navigatorState.currentState?.pop();
          return false;
        }

        if (selected.index != 0) {
          setState(() => selected.index = 0);
          _navigatorState.currentState?.pushReplacementNamed(selected.name);
        }

        return false;
      },
      child: sidebar
          ? _sidebarScaffold(context, navItems, profileItem)
          : Scaffold(
              extendBody: true,
              body: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  // Üveg: színes fények a fő oldalak MÖGÖTT, az oldalak háttere
                  // átlátszó, így a menüsáv és a szűrők üvegének van mit megtörnie.
                  if (isGlassTheme(context))
                    Positioned.fill(
                      child: GlassBackdrop(
                        background: Theme.of(context).scaffoldBackgroundColor,
                      ),
                    ),
                  _pageNavigator(),
                  // A lista elhalványul a lebegő menüsor mögött (üvegnél a
                  // menüsor maga mossa el, ami mögötte van)
                  if (!isGlassTheme(context))
                    IgnorePointer(
                      child: Container(
                        height: 96.0 + MediaQuery.of(context).padding.bottom,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Theme.of(context).scaffoldBackgroundColor
                                  .withValues(alpha: 0.0),
                              Theme.of(context).scaffoldBackgroundColor,
                            ],
                            stops: const [0.0, 0.55],
                          ),
                        ),
                      ),
                    ),
                  _tourCard(),
                ],
              ),
              // During the tour the bar is locked (and dimmed a little): the tour
              // switches the pages itself.
              bottomNavigationBar: ValueListenableBuilder<int?>(
                valueListenable: LiveTour.step,
                builder: (context, step, child) => IgnorePointer(
                  ignoring: step != null,
                  child: AnimatedOpacity(
                    opacity: step != null ? .55 : 1,
                    duration: const Duration(milliseconds: 200),
                    child: child,
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Status bar
                    const StatusBar(),

                    // Floating Bottom Navigation Bar. Back from a Több page it
                    // slides up from the bottom (MoreMenuBar).
                    ValueListenableBuilder<bool>(
                      valueListenable: MoreMenuBar.hidden,
                      builder: (context, hidden, child) => AnimatedSlide(
                        // Apple's native bar stays in place under the page:
                        // moved off the screen, iOS dropped it, and it popped
                        // back about 0.4 s after the return.
                        offset:
                            hidden && !(Platform.isIOS && isGlassTheme(context))
                            ? const Offset(0, 1.4)
                            : Offset.zero,
                        duration:
                            hidden || MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 420),
                        curve: Curves.easeOutQuart,
                        child: child,
                      ),
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _navCompact,
                        builder: (context, compact, child) => AnimatedScale(
                          // scrolling down shrinks the bar a little, up restores it.
                          // Not Apple's native glass bar on iPhone: it follows the
                          // resize with its own spring, so it bounced back and forth.
                          scale:
                              compact &&
                                  !(Platform.isIOS && isGlassTheme(context))
                              ? 0.86
                              : 1.0,
                          alignment: Alignment.bottomCenter,
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          child: child,
                        ),
                        child: Navbar(
                          selectedIndex: selected.index,
                          onSelected: onPageSelected,
                          items: [...navItems, moreItem],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  /// The pages' own navigator, the same in both layouts (its key keeps the
  /// open page when the tablet is turned).
  Widget _pageNavigator() => NotificationListener<ScrollUpdateNotification>(
    onNotification: _onPageScroll,
    child: Builder(
      builder: (context) {
        final navigator = Navigator(
          key: _navigatorState,
          observers: [_navObserver],
          initialRoute: selected.name,
          onGenerateRoute: (settings) => navigationRouteHandler(settings),
        );
        if (!isGlassTheme(context)) return navigator;
        final theme = Theme.of(context);
        return GlassPageBackground(
          color: theme.scaffoldBackgroundColor,
          child: Theme(
            data: theme.copyWith(scaffoldBackgroundColor: Colors.transparent),
            child: navigator,
          ),
        );
      },
    ),
  );

  /// Live tour card, above everything.
  Widget _tourCard() => ValueListenableBuilder<int?>(
    valueListenable: LiveTour.step,
    builder: (context, i, _) => i == null
        ? const SizedBox.shrink()
        : Positioned.fill(
            child: LiveTourOverlay(
              index: i,
              onNext: () => LiveTour.step.value = i + 1,
              onBack: () => LiveTour.step.value = i - 1,
              onClose: _closeTour,
            ),
          ),
  );

  void _syncSidebarShown(bool shown) {
    if (sidebarShown.value == shown) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      sidebarShown.value = mounted && shown;
    });
  }

  /// Tablet held sideways: sidebar on the left, pages on the right.
  Widget _sidebarScaffold(
    BuildContext context,
    List<NavItem> navItems,
    NavItem profileItem,
  ) {
    return Scaffold(
      // the keyboard must not squeeze the sidebar; the pages' own Scaffolds
      // still make room for it
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // Üveg: one backdrop behind everything, sidebar included
          if (isGlassTheme(context))
            Positioned.fill(
              child: GlassBackdrop(
                background: Theme.of(context).scaffoldBackgroundColor,
              ),
            ),
          Row(
            children: [
              // locked during the tour, which switches the pages itself
              ValueListenableBuilder<int?>(
                valueListenable: LiveTour.step,
                builder: (context, step, child) =>
                    IgnorePointer(ignoring: step != null, child: child),
                child: LargeSidebar(
                  items: navItems,
                  selectedIndex: selected.index,
                  onSelected: onPageSelected,
                  extras: [
                    ...moreMenuPages(context),
                    ...moreMenuEntries(context),
                  ],
                  selectedExtra: _sidePage,
                  onExtra: _openSidePage,
                  profileItem: profileItem,
                  onProfile: () => Navigator.of(
                    context,
                    rootNavigator: true,
                  ).push(moreMenuRoute(const ProfileScreen())),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Expanded(
                      child: LayoutBuilder(
                        builder: (context, box) {
                          // One-column pages keep a readable width in the middle.
                          final twoColumn =
                              _sidePage == null &&
                              (selected.name == "grades" ||
                                  selected.name == "home");
                          final layout = largePageLayout(
                            box.maxWidth,
                            twoColumn: twoColumn,
                          );
                          final w = layout.page;
                          final mq = MediaQuery.of(context);
                          return Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: w,
                                  child: MediaQuery(
                                    data: mq.copyWith(
                                      size: Size(w, box.maxHeight),
                                      // the sidebar "hinge" is in window coordinates
                                      displayFeatures: const [],
                                      padding: mq.padding.copyWith(left: 0),
                                    ),
                                    // Own semantics node: the routes' barrier
                                    // would hide the sidebar from TalkBack.
                                    child: Semantics(
                                      container: true,
                                      explicitChildNodes: true,
                                      child: _pageNavigator(),
                                    ),
                                  ),
                                ),
                                if (layout.sideColumn)
                                  LargeSideColumn(
                                    showToday: _sidePage != null ||
                                        selected.name != "timetable",
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    const StatusBar(),
                  ],
                ),
              ),
            ],
          ),
          _tourCard(),
        ],
      ),
    );
  }

  NavItem _buildNavItem(
    BuildContext context, {
    required String page,
    required String navFirstName,
    required UpdateProvider navUpdateProvider,
    required UserProvider user,
  }) {
    final color = Theme.of(context).colorScheme.secondary;
    switch (page) {
      case "home":
        return NavItem(
          sfSymbol: 'house',
          title: "home".i18n,
          icon: Stack(
            alignment: AlignmentDirectional.center,
            children: [
              SvgPicture.asset(
                'assets/svg/menu_icons/today.svg',
                color: color,
                height: 24,
              ),
              Transform.translate(
                offset: const Offset(0, 1.6),
                child: Text(
                  DateTime.now().day.toString(),
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w600,
                    fontSize: DateTime.now().day > 9 ? 12.1 : null,
                  ),
                ),
              ),
            ],
          ),
          activeIcon: Stack(
            alignment: AlignmentDirectional.center,
            children: [
              SvgPicture.asset(
                'assets/svg/menu_icons/today_selected.svg',
                color: color,
                height: 24,
              ),
              Transform.translate(
                offset: const Offset(0, 1.8),
                child: Text(
                  DateTime.now().day.toString(),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.background,
                    fontWeight: FontWeight.w500,
                    fontSize: DateTime.now().day > 9 ? 12.1 : null,
                  ),
                ),
              ),
            ],
          ),
        );
      case "grades":
        return NavItem(
          sfSymbol: 'bookmark',
          title: "grades".i18n,
          icon: SvgPicture.asset(
            'assets/svg/menu_icons/grades.svg',
            color: color,
            height: 22,
          ),
          activeIcon: SvgPicture.asset(
            'assets/svg/menu_icons/grades_selected.svg',
            color: color,
            height: 22,
          ),
        );
      case "children":
        return NavItem(
          sfSymbol: 'person.2',
          title: "children".i18n,
          icon: Icon(Icons.family_restroom_outlined, color: color, size: 24),
          activeIcon: Icon(Icons.family_restroom, color: color, size: 24),
        );
      case "timetable":
        return NavItem(
          sfSymbol: 'calendar',
          title: "timetable".i18n,
          icon: SvgPicture.asset(
            'assets/svg/menu_icons/timetable.svg',
            color: color,
            height: 22,
          ),
          activeIcon: SvgPicture.asset(
            'assets/svg/menu_icons/timetable_selected.svg',
            color: color,
            height: 22,
          ),
        );
      case "messages":
        return NavItem(
          sfSymbol: 'tray',
          title: "messages".i18n,
          icon: SvgPicture.asset(
            'assets/svg/menu_icons/inbox.svg',
            color: color,
            height: 22,
          ),
          activeIcon: SvgPicture.asset(
            'assets/svg/menu_icons/inbox_selected.svg',
            color: color,
            height: 22,
          ),
        );
      case "absences":
        return NavItem(
          sfSymbol: 'calendar.badge.exclamationmark',
          title: "absences".i18n,
          icon: SvgPicture.asset(
            'assets/svg/menu_icons/absences.svg',
            color: color,
            height: 22,
          ),
          activeIcon: SvgPicture.asset(
            'assets/svg/menu_icons/absences_selected.svg',
            color: color,
            height: 22,
          ),
        );
      case "notes":
        return NavItem(
          sfSymbol: 'note.text',
          title: "notes".i18n,
          icon: SvgPicture.asset(
            'assets/svg/menu_icons/notes.svg',
            color: color,
            height: 22,
          ),
          activeIcon: SvgPicture.asset(
            'assets/svg/menu_icons/notes_selected.svg',
            color: color,
            height: 22,
          ),
        );
      default:
        return NavItem(
          sfSymbol: 'square.grid.2x2',
          title: page,
          icon: const Icon(Icons.circle_outlined),
          activeIcon: const Icon(Icons.circle),
        );
    }
  }

  /// The bar's pages (the "Gyermekek" overview is in the "Több" menu).
  List<String> _navOrder() => settings.navbarOrder;

  void onPageSelected(int index) {
    _navCompact.value = false;
    final navbarOrder = _navOrder();
    // "Több" button is always the last item
    if (index == navbarOrder.length) {
      switch (settings.vibrate) {
        case VibrationStrength.light:
          HapticFeedback.lightImpact();
          break;
        case VibrationStrength.medium:
          HapticFeedback.mediumImpact();
          break;
        case VibrationStrength.strong:
          HapticFeedback.heavyImpact();
          break;
        default:
      }
      MoreMenu.show(context);
      return;
    }

    // Vibrate, then set the active screen
    if (selected.index != index) {
      switch (settings.vibrate) {
        case VibrationStrength.light:
          HapticFeedback.lightImpact();
          break;
        case VibrationStrength.medium:
          HapticFeedback.mediumImpact();
          break;
        case VibrationStrength.strong:
          HapticFeedback.heavyImpact();
          break;
        default:
      }
      setState(() => selected.index = index);
      _showSelected();
    } else if (_sidePage != null) {
      navigator?.popUntil((r) => r.isFirst);
    }
  }
}
