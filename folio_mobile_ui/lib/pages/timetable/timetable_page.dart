import 'dart:math';
import 'package:folio/ui/tinta_scroll_physics.dart';
import 'package:animations/animations.dart';
import 'package:i18n_extension/i18n_extension.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/models/settings.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_kreta_api/models/week.dart';
import 'package:folio_kreta_api/providers/school_calendar_provider.dart';
import 'package:folio_kreta_api/providers/timetable_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_mobile_ui/screens/onboarding/live_tour.dart';
import 'package:folio_mobile_ui/common/bottom_sheet_menu/bottom_sheet_menu.dart';
import 'package:folio_mobile_ui/common/bottom_sheet_menu/rounded_bottom_sheet.dart';
import 'package:folio_mobile_ui/common/dot.dart';
import 'package:folio_mobile_ui/common/empty.dart';
import 'package:folio_mobile_ui/common/system_chrome.dart';
import 'package:folio_kreta_api/controllers/timetable_controller.dart';
import 'package:folio_mobile_ui/common/widgets/lesson/lesson_viewable.dart';
import 'package:folio_mobile_ui/pages/timetable/fs_timetable.dart';
import 'package:folio_mobile_ui/screens/navigation/navigation_route_handler.dart';
import 'package:folio_mobile_ui/screens/navigation/navigation_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:folio_mobile_ui/common/ink_motion.dart';
import 'package:folio_mobile_ui/common/ink_stroke.dart';
import 'package:flutter/services.dart';
import 'package:folio_mobile_ui/common/haptic.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:folio/helpers/timetable_labels.dart';
import 'package:folio/helpers/timetable_insights.dart';
import 'package:folio_mobile_ui/pages/timetable/break_card.dart';
import 'dart:async';
import 'timetable_page.i18n.dart';

class TimetablePage extends StatefulWidget {
  const TimetablePage({super.key, this.initialDay, this.initialWeek});

  final DateTime? initialDay;
  final Week? initialWeek;

  static void jump(BuildContext context,
      {Week? week, DateTime? day, Lesson? lesson}) {
    // Go to timetable page with arguments
    NavigationScreen.of(context)
        ?.customRoute(navigationPageRoute((context) => TimetablePage(
              initialDay: lesson?.date ?? day,
              initialWeek: lesson?.date != null
                  ? Week.fromDate(lesson!.date)
                  : day != null
                      ? Week.fromDate(day)
                      : week,
            )));

    NavigationScreen.of(context)?.setPage("timetable");

    // Show initial Lesson
    // if (lesson != null) LessonView.show(lesson, context: context);
    // changed to new popup
    if (lesson != null) {
      TimetableLessonPopup.show(context: context, lesson: lesson);
    }
  }

  @override
  TimetablePageState createState() => TimetablePageState();
}

class TimetablePageState extends State<TimetablePage>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late UserProvider user;
  late TimetableProvider timetableProvider;
  late SettingsProvider settingsProvider;
  late DatabaseProvider db;

  late String firstName;

  late TimetableController _controller;
  late TabController _tabController;

  late Widget empty;

  Map<String, String> customLessonDesc = {};

  int _getDayIndex(DateTime date) {
    int index = 0;
    if (_controller.days == null || (_controller.days?.isEmpty ?? true)) {
      return index;
    }

    // find the first day with upcoming lessons
    index = _controller.days!.indexWhere((day) => day.last.end.isAfter(date));
    if (index == -1) {
      // nothing left this week: today if it has a tab, else the first day
      index = max(
          _controller.days!.indexWhere((d) => _sameDate(d.first.date, date)),
          0);
    }

    return index;
  }

  // Update timetable on user change
  Future<void> _userListener() async {
    await Provider.of<TimetableProvider>(context, listen: false).restoreUser();
    if (!mounted) return;
    await Provider.of<KretaClient>(context, listen: false).refreshLogin();
    if (mounted) _controller.jump(_controller.currentWeek, context: context);
  }

  // When the app comes to foreground, refresh the timetable
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (mounted) _controller.jump(_controller.currentWeek, context: context);
    }
  }

  @override
  void initState() {
    super.initState();

    // Initalize controllers
    // getCustom() runs from the controller listener below, so these must be set first.
    user = Provider.of<UserProvider>(context, listen: false);
    db = Provider.of<DatabaseProvider>(context, listen: false);

    _controller = TimetableController();
    _tabController = TabController(length: 0, vsync: this, initialIndex: 0);

    empty = Empty(subtitle: "empty".i18n);

    bool initial = true;

    // Only update the TabController on week changes
    _controller.addListener(() {
      if (_controller.days == null) return;
      // Refresh custom descriptions when timetable data changes
      getCustom();
      setState(() {
        _tabController = TabController(
          length: _controller.days!.length,
          vsync: this,
          initialIndex:
              min(_tabController.index, max(_controller.days!.length - 1, 0)),
        );

        if (initial ||
            _controller.previousWeekId != _controller.currentWeekId) {
          _tabController
              .animateTo(_getDayIndex(widget.initialDay ?? DateTime.now()));
        }
        initial = false;

        // Empty is updated once every week change
        empty = Empty(subtitle: "empty".i18n);
      });
    });

    if (mounted) {
      if (widget.initialWeek != null) {
        _controller.jump(widget.initialWeek!, context: context, initial: true);
      } else {
        _controller.jump(_controller.currentWeek,
            context: context, initial: true, skip: true);
      }
    }

    // push timetable to calendar (calendar sync removed)

    // Listen for user changes
    user.addListener(_userListener);

    // A sync elsewhere (pull-to-refresh, resume) updates the provider; show it.
    timetableProvider = Provider.of<TimetableProvider>(context, listen: false);
    timetableProvider.addListener(_timetableListener);

    // listen for lesson customization
    getCustom();

    // Register listening for app state changes to refresh the timetable
    WidgetsBinding.instance.addObserver(this);

    // Keep "X perc van hátra" and the lesson progress bar current
    _minuteTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  Timer? _minuteTimer;

  @override
  void dispose() {
    _minuteTimer?.cancel();
    _tabController.dispose();
    _controller.dispose();
    user.removeListener(_userListener);
    timetableProvider.removeListener(_timetableListener);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _timetableListener() {
    if (mounted) _controller.refreshDays(context);
  }

  String dayTitle(int index) {
    // Sometimes when changing weeks really fast,
    // controller.days might be null or won't include index
    try {
      return DateFormat("EEEE", I18n.of(context).locale.languageCode)
          .format(_controller.days![index].first.date);
    } catch (e) {
      return "timetable".i18n;
    }
  }

  /// "9. hét", or "9. hét · A" when the school has A/B weeks. The number
  /// comes from KRÉTA when it told us, otherwise we count ourselves.
  String _weekTitle(BuildContext context) {
    final info = Provider.of<SchoolCalendarProvider>(context)
        .weekOf(_controller.currentWeek.start);
    final number = info?.number ?? _controller.currentWeekId + 1;
    final ab = info?.shortLabel;
    return "$number. ${"week".i18n}${ab != null ? " · $ab" : ""}";
  }

  void getCustom() async {
    customLessonDesc =
        await db.userQuery.getCustomLessonDescriptions(userId: user.id!);
  }

  @override
  Widget build(BuildContext context) {
    user = Provider.of<UserProvider>(context, listen: false);
    timetableProvider = Provider.of<TimetableProvider>(context, listen: false);
    settingsProvider = Provider.of<SettingsProvider>(context);

    // Pre-compute per-day values once per build, not inside itemBuilder
    final now = DateTime.now();
    final locale = I18n.of(context).locale.languageCode;
    final dayLabels = _controller.days != null
        ? List<String>.generate(
            _controller.days!.length,
            (i) => dayTabLabel(_controller.days![i].first.date, locale),
          )
        : <String>[];
    final swapDescPerDay = _controller.days != null
        ? List<bool>.generate(_controller.days!.length, (i) {
            final day = _controller.days![i];
            if (day.isEmpty) return false;
            final swapCount =
                day.fold<int>(0, (s, l) => s + (l.swapDesc ? 1 : 0));
            return swapCount >= day.length * .5;
          })
        : <bool>[];

    return Scaffold(
      key: _scaffoldKey,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        children: [
          // ─── Accent Header ─────────────────────────────────────────────
          Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(28.0)),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title row: spinner + "Órarend" + inline week selector + more
                        Padding(
                          padding:
                              const EdgeInsets.fromLTRB(20.0, 12.0, 8.0, 0.0),
                          child: Row(
                            children: [
                              // Loading spinner
                              () {
                                final show = _controller.days == null ||
                                    (_controller.loadType != LoadType.offline &&
                                        _controller.loadType !=
                                            LoadType.online);
                                const duration = Duration(milliseconds: 150);
                                return AnimatedOpacity(
                                  opacity: show ? 1.0 : 0.0,
                                  duration: duration,
                                  child: AnimatedContainer(
                                    duration: duration,
                                    width: show ? 26.0 : 0.0,
                                    child: Padding(
                                      padding:
                                          const EdgeInsets.only(right: 8.0),
                                      child: CupertinoActivityIndicator(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimaryContainer),
                                    ),
                                  ),
                                );
                              }(),
                              // "Órarend" title
                              Expanded(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    "timetable".i18n,
                                    maxLines: 1,
                                    style: TextStyle(
                                      fontSize: 28.0,
                                      fontWeight: FontWeight.w800,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              // Compact inline week selector
                              Container(
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onPrimaryContainer
                                      .withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(24.0),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GestureDetector(
                                      onTap: _controller.currentWeekId == 0
                                          ? null
                                          : () {
                                              performHapticFeedback(
                                                  settingsProvider.vibrate);
                                              setState(() => _controller
                                                  .previous(context));
                                            },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12.0, vertical: 11.0),
                                        child: Icon(
                                          Icons.keyboard_arrow_left_rounded,
                                          size: 20.0,
                                          color: _controller.currentWeekId == 0
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .onPrimaryContainer
                                                  .withValues(alpha: 0.3)
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .onPrimaryContainer,
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: () {
                                        performHapticFeedback(
                                            settingsProvider.vibrate);
                                        setState(() {
                                          _controller.current();
                                          if (mounted) {
                                            _controller.jump(
                                              _controller.currentWeek,
                                              context: context,
                                              loader: _controller
                                                      .currentWeekId !=
                                                  _controller.previousWeekId,
                                            );
                                          }
                                          _tabController.animateTo(
                                              _getDayIndex(DateTime.now()));
                                        });
                                      },
                                      child: AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 250),
                                        transitionBuilder: (Widget child,
                                            Animation<double> animation) {
                                          return FadeTransition(
                                              opacity: animation, child: child);
                                        },
                                        child: Text(
                                          _weekTitle(context),
                                          key: ValueKey<String>(
                                              _weekTitle(context)),
                                          style: TextStyle(
                                            fontSize: 15.0,
                                            fontWeight: FontWeight.w600,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onPrimaryContainer,
                                          ),
                                        ),
                                      ),
                                    ),
                                    GestureDetector(
                                      onTap: _controller.currentWeekId == 51
                                          ? null
                                          : () {
                                              performHapticFeedback(
                                                  settingsProvider.vibrate);
                                              setState(() =>
                                                  _controller.next(context));
                                            },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12.0, vertical: 11.0),
                                        child: Icon(
                                          Icons.keyboard_arrow_right_rounded,
                                          size: 20.0,
                                          color: _controller.currentWeekId == 51
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .onPrimaryContainer
                                                  .withValues(alpha: 0.3)
                                              : Theme.of(context)
                                                  .colorScheme
                                                  .onPrimaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              // More / settings button
                              LiveTour.target(
                                "timetable_menu",
                                IconButton(
                                  splashRadius: 24.0,
                                  onPressed: () {
                                    performHapticFeedback(
                                        settingsProvider.vibrate);
                                    showQuickSettings(context);
                                  },
                                  icon: Icon(Icons.more_horiz_rounded,
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer),
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Day tab bar
                        if (_tabController.length > 0)
                          ListenableBuilder(
                            listenable: _tabController,
                            builder: (context, _) => TabBar(
                              controller: _tabController,
                              dividerColor: Colors.transparent,
                              labelPadding: EdgeInsets.zero,
                              labelColor:
                                  Theme.of(context).colorScheme.secondary,
                              unselectedLabelColor: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer
                                  .withValues(alpha: 0.65),
                              labelStyle: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                              unselectedLabelStyle: const TextStyle(
                                fontWeight: FontWeight.w500,
                              ),
                              indicatorSize: TabBarIndicatorSize.tab,
                              indicatorPadding: const EdgeInsets.symmetric(
                                  horizontal: 8.0),
                              indicator: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .secondary
                                    .withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(14.0),
                              ),
                              overlayColor: WidgetStateProperty.all(
                                  const Color(0x00000000)),
                              splashFactory: NoSplash.splashFactory,
                              onTap: (_) => performHapticFeedback(
                                  settingsProvider.vibrate),
                              padding: const EdgeInsets.fromLTRB(
                                  12.0, 8.0, 12.0, 14.0),
                              tabs:
                                  List.generate(_tabController.length, (index) {
                                final isToday = _sameDate(
                                    _controller.days![index].first.date, now);
                                final label = dayLabels[index];
                                return Tab(
                                  height: 50.0,
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          label,
                                          maxLines: 1,
                                          softWrap: false,
                                          style: const TextStyle(
                                            fontSize: 20.0,
                                            fontWeight: FontWeight.w700,
                                            height: 1.1,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 2.0),
                                      Text(
                                        _controller.days![index].first.date.day
                                            .toString(),
                                        style: const TextStyle(
                                          height: 1.0,
                                          fontWeight: FontWeight.w500,
                                          fontSize: 14.0,
                                        ),
                                      ),
                                      const SizedBox(height: 3.0),
                                      SizedBox(
                                        width: 18.0,
                                        height: 3.0,
                                        child: isToday
                                            ? TodayUnderline(
                                                color: Theme.of(context)
                                                    .colorScheme
                                                    .secondary)
                                            : null,
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const InkStroke(style: InkStyle.still),
              ]),
          // ─── Timetable content ─────────────────────────────────────────
          Expanded(
            child: PageTransitionSwitcher(
              transitionBuilder: (
                Widget child,
                Animation<double> primaryAnimation,
                Animation<double> secondaryAnimation,
              ) {
                return FadeThroughTransition(
                  animation: primaryAnimation,
                  secondaryAnimation: secondaryAnimation,
                  fillColor: Theme.of(context).scaffoldBackgroundColor,
                  child: child,
                );
              },
              child: _controller.days != null
                  ? Column(
                      key: Key(_controller.currentWeek.toString()),
                      children: [
                        _tabController.length > 0
                            ? Expanded(
                                child: TabBarView(
                                  physics: const TintaScrollPhysics(),
                                  controller: _tabController,
                                  children: List.generate(
                                    _controller.days!.length,
                                    (tab) => TintaRefresh(
                                      onRefresh: () => mounted
                                          ? _controller.jump(
                                              _controller.currentWeek,
                                              context: context,
                                              loader: false)
                                          : Future.value(null),
                                      color: Theme.of(context)
                                          .colorScheme
                                          .secondary,
                                      child: LayoutBuilder(
                                          builder: (context, box) {
                                        Widget item(int index, [double? slot]) {
                                          if (_controller.days == null) {
                                            return Container();
                                          }

                                          // The week may have changed since
                                          // this tab was built (week switch):
                                          // the day or lesson can be gone.
                                          if (tab >= _controller.days!.length ||
                                              tab >= swapDescPerDay.length) {
                                            return const SizedBox.shrink();
                                          }
                                          int len =
                                              _controller.days![tab].length;
                                          if (isNonSchoolDay(
                                              _controller.days![tab])) {
                                            return index == 0
                                                ? BreakCard(
                                                    span: breakSpanFor(
                                                        _controller.days!,
                                                        tab,
                                                        DateTime.now(),
                                                        calendar: Provider.of<
                                                                    SchoolCalendarProvider>(
                                                                context,
                                                                listen: false)
                                                            .items))
                                                : const SizedBox.shrink();
                                          }
                                          if (index >= len) {
                                            return const SizedBox.shrink();
                                          }
                                          final Lesson lesson =
                                              _controller.days![tab][index];
                                          final Lesson? before =
                                              len + index > len
                                                  ? _controller.days![tab]
                                                      [index - 1]
                                                  : null;
                                          final bool swapDescDay =
                                              swapDescPerDay[tab];

                                          return RepaintBoundary(
                                            child: Column(
                                              children: [
                                                if (before != null &&
                                                    settingsProvider
                                                        .showBreaks &&
                                                    gapMinutes(
                                                            before, lesson) !=
                                                        null)
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            left: 50.0,
                                                            top: 2.0,
                                                            bottom: 6.0),
                                                    child: Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      children: [
                                                        Text(
                                                          '${gapMinutes(before, lesson)} ${'break_minutes'.i18n}',
                                                          style: TextStyle(
                                                            fontSize: 11.0,
                                                            fontWeight:
                                                                FontWeight.w500,
                                                            color: AppColors.of(
                                                                    context)
                                                                .text
                                                                .withValues(
                                                                    alpha: 0.5),
                                                          ),
                                                        ),
                                                        if (now.isBefore(
                                                                lesson.start) &&
                                                            now.isAfter(before
                                                                .end)) ...[
                                                          const SizedBox(
                                                              width: 6.0),
                                                          Dot(
                                                            color: Theme.of(
                                                                    context)
                                                                .colorScheme
                                                                .secondary
                                                                .withValues(
                                                                    alpha: .5),
                                                            size: 8.0,
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ),
                                                _slot(
                                                    slot,
                                                    LessonViewable(
                                                      fill: slot != null,
                                                      lesson,
                                                      swapDesc: swapDescDay,
                                                      customDesc:
                                                          customLessonDesc[
                                                                  lesson.id] ??
                                                              lesson
                                                                  .description,
                                                      showSubTiles:
                                                          settingsProvider
                                                              .qTimetableSubTiles,
                                                    )),
                                              ],
                                            ),
                                          );
                                        }

                                        if (_controller.days == null ||
                                            tab >= _controller.days!.length) {
                                          return const SizedBox.shrink();
                                        }
                                        final day = _controller.days![tab];
                                        final bottomPad = MediaQuery.of(context)
                                                .padding
                                                .bottom +
                                            8.0;
                                        // Tömör órarend: the lessons share the
                                        // screen height (no scrolling), as
                                        // long as each still gets enough room.
                                        final slot = context.select<
                                                        SettingsProvider, bool>(
                                                    (s) =>
                                                        s.compactTimetable) &&
                                                !isNonSchoolDay(day)
                                            ? compactSlotHeight(
                                                available: box.maxHeight -
                                                    8.0 -
                                                    bottomPad,
                                                lessons: day.length,
                                                breakRows: settingsProvider
                                                        .showBreaks
                                                    ? [
                                                        for (var i = 1;
                                                            i < day.length;
                                                            i++)
                                                          if (gapMinutes(
                                                                  day[i - 1],
                                                                  day[i]) !=
                                                              null)
                                                            1
                                                      ].length
                                                    : 0,
                                                breakRowHeight: 22.0,
                                              )
                                            : null;
                                        return ListView.builder(
                                          padding: EdgeInsets.fromLTRB(
                                              10.0, 8.0, 10.0, bottomPad),
                                          physics: const TintaScrollPhysics(
                                              parent:
                                                  AlwaysScrollableScrollPhysics()),
                                          itemCount: day.length,
                                          itemBuilder: (context, index) =>
                                              item(index, slot),
                                        );
                                      }),
                                    ),
                                  ),
                                ),
                              )
                            : Expanded(
                                child: Center(child: empty),
                              ),
                      ],
                    )
                  : const SizedBox(),
            ),
          ),
        ],
      ),
    );
  }

  void showQuickSettings(BuildContext context) {
    // No backgroundColor: in Üveg the page colour is transparent, and an
    // explicit colour skips the glass sheet, leaving the menu with no panel.
    showRoundedModalBottomSheet(
      context,
      child: BottomSheetMenu(items: [
        Container(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.0),
              color: Theme.of(context).colorScheme.surface),
          child: ListTile(
            contentPadding: const EdgeInsets.only(left: 16.0, right: 10.0),
            title: Row(
              children: [
                const Icon(Icons.dashboard_rounded),
                const SizedBox(
                  width: 10.0,
                ),
                Text('full_screen_timetable'.i18n),
              ],
            ),
            onTap: () {
              performHapticFeedback(settingsProvider.vibrate);
              if (_tabController.length == 0) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                  content: Text("empty_timetable".i18n),
                  duration: const Duration(seconds: 2),
                ));
                return;
              }

              Navigator.of(context, rootNavigator: true).pop();

              Navigator.of(context, rootNavigator: true)
                  .push(CupertinoPageRoute(
                builder: (context) => FSTimetable(
                  controller: _controller,
                ),
              ))
                  .then((_) {
                SystemChrome.setPreferredOrientations(
                    [DeviceOrientation.portraitUp]);
                if (context.mounted) setSystemChrome(context);
              });
            },
          ),
        ),
        const SizedBox(
          height: 10.0,
        ),
        Container(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.0),
              color: Theme.of(context).colorScheme.surface),
          child: SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.only(left: 16.0, right: 10.0),
            title: Row(
              children: [
                const Icon(Icons.local_cafe_rounded),
                const SizedBox(
                  width: 10.0,
                ),
                Text('show_breaks'.i18n),
              ],
            ),
            value: Provider.of<SettingsProvider>(context, listen: false)
                .showBreaks,
            onChanged: (v) {
              performHapticFeedback(settingsProvider.vibrate);
              Provider.of<SettingsProvider>(context, listen: false)
                  .update(showBreaks: v);

              Navigator.of(context, rootNavigator: true).pop();
            },
          ),
        ),
        const SizedBox(
          height: 10.0,
        ),
        Container(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.0),
              color: Theme.of(context).colorScheme.surface),
          child: SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.only(left: 16.0, right: 10.0),
            title: Row(
              children: [
                const Icon(Icons.view_headline_rounded),
                const SizedBox(
                  width: 10.0,
                ),
                Expanded(child: Text('compact_timetable'.i18n)),
              ],
            ),
            value: Provider.of<SettingsProvider>(context, listen: false)
                .compactTimetable,
            onChanged: (v) {
              performHapticFeedback(settingsProvider.vibrate);
              Provider.of<SettingsProvider>(context, listen: false)
                  .update(compactTimetable: v);

              Navigator.of(context, rootNavigator: true).pop();
            },
          ),
        ),
        const SizedBox(
          height: 10.0,
        ),
        Container(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.0),
              color: Theme.of(context).colorScheme.surface),
          child: ListTile(
            contentPadding: const EdgeInsets.only(left: 16.0, right: 16.0),
            title: Row(
              children: [
                const Icon(Icons.visibility_off_rounded),
                const SizedBox(
                  width: 10.0,
                ),
                Expanded(child: Text('hidden_lessons'.i18n)),
                Text(
                  '${timetableProvider.hiddenRules.length}',
                  style: TextStyle(
                      color: AppColors.of(context).text.withValues(alpha: .5)),
                ),
              ],
            ),
            onTap: () {
              performHapticFeedback(settingsProvider.vibrate);
              Navigator.of(context, rootNavigator: true).pop();
              showRoundedModalBottomSheet(
                context,
                child: const _HiddenLessonsSheet(),
              );
            },
          ),
        ),
        // SwitchListTile.adaptive(
        //   title: Row(
        //     children: [
        //       const Icon(Icons.access_time_rounded),
        //       const SizedBox(
        //         width: 10.0,
        //       ),
        //       Text('show_lesson_num'.i18n),
        //     ],
        //   ),
        //   value: Provider.of<SettingsProvider>(context, listen: false)
        //       .qTimetableLessonNum,
        //   onChanged: (v) {
        //     Provider.of<SettingsProvider>(context, listen: false)
        //         .update(qTimetableLessonNum: v);

        //     Navigator.of(context, rootNavigator: true).pop();
        //   },
        // ),
        const SizedBox(
          height: 10.0,
        ),
        Container(
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.0),
              color: Theme.of(context).colorScheme.surface),
          child: SwitchListTile.adaptive(
            contentPadding: const EdgeInsets.only(left: 16.0, right: 10.0),
            title: Row(
              children: [
                const Icon(Icons.edit_document),
                const SizedBox(width: 10.0),
                Text('show_exams_homework'.i18n),
              ],
            ),
            value: Provider.of<SettingsProvider>(context, listen: false)
                .qTimetableSubTiles,
            onChanged: (v) {
              performHapticFeedback(settingsProvider.vibrate);
              Provider.of<SettingsProvider>(context, listen: false)
                  .update(qTimetableSubTiles: v);
              Navigator.of(context, rootNavigator: true).pop();
            },
          ),
        ),
      ]),
    );
  }
}

// difference.inDays is not reliable
bool _sameDate(DateTime a, DateTime b) =>
    (a.year == b.year && a.month == b.month && a.day == b.day);

/// The lessons hidden on every week, each with a "show again" button.
class _HiddenLessonsSheet extends StatelessWidget {
  const _HiddenLessonsSheet();

  @override
  Widget build(BuildContext context) {
    final timetable = Provider.of<TimetableProvider>(context);
    final rules = timetable.hiddenRules.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final muted = AppColors.of(context).text.withValues(alpha: .55);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20.0, 4.0, 20.0, 20.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('hidden_lessons'.i18n,
              style:
                  const TextStyle(fontSize: 17.0, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4.0),
          Text('hidden_lessons_desc'.i18n,
              style: TextStyle(fontSize: 13.0, color: muted)),
          const SizedBox(height: 12.0),
          if (rules.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: Text('hidden_lessons_empty'.i18n,
                  style: TextStyle(fontSize: 14.0, color: muted)),
            ),
          for (final r in rules)
            Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Container(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(12.0),
                ),
                padding: const EdgeInsets.only(left: 14.0, right: 4.0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(r.value,
                          style: const TextStyle(
                              fontSize: 15.0, fontWeight: FontWeight.w600)),
                    ),
                    TextButton(
                      onPressed: () => timetable.unhideLesson(r.key),
                      child: Text('show_again'.i18n),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// MediaQuery's bottom padding already leaves room for the floating menu bar.

/// In the tömör órarend a lesson is at least [height] tall, so the day fills
/// the screen; one with more in it (homework, substitute, progress bar) gets
/// the room it needs instead of being cut off.
Widget _slot(double? height, Widget child) => height == null
    ? child
    : ConstrainedBox(
        constraints: BoxConstraints(minHeight: height),
        child: IntrinsicHeight(child: child),
      );

/// Height of one lesson in the screen-filling tömör órarend: the screen
/// shared by the lessons (8–9 fit without scrolling), or null when even a
/// one-line lesson would not fit (then the list scrolls as before). Few
/// lessons grow, up to [max], so the day doesn't sit in the top half.
double? compactSlotHeight({
  required double available,
  required int lessons,
  required int breakRows,
  required double breakRowHeight,
  double min = 36.0,
  double max = 160.0,
}) {
  if (lessons <= 0 || !available.isFinite) return null;
  final h = (available - breakRows * breakRowHeight) / lessons;
  if (h < min) return null;
  return h > max ? max : h;
}
