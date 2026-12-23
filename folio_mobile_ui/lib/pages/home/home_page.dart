// ignore_for_file: dead_code
import 'package:folio/helpers/family_accounts.dart';
import 'package:folio/ui/tinta_scroll_physics.dart';
import 'package:folio/models/user.dart';

import 'dart:math';

import 'package:google_fonts/google_fonts.dart';
import 'package:folio/api/providers/live_card_provider.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio/utils/format.dart';
import 'package:i18n_extension/i18n_extension.dart';
import 'package:intl/intl.dart';
import 'package:animated_list_plus/animated_list_plus.dart';
import 'package:folio/api/providers/update_provider.dart';
import 'package:folio/api/providers/sync.dart';
import 'package:confetti/confetti.dart';
import 'package:folio/helpers/celebration.dart';
import 'package:folio/models/settings.dart';
import 'package:folio_kreta_api/providers/absence_provider.dart';
import 'package:folio_kreta_api/providers/event_provider.dart';
import 'package:folio_kreta_api/providers/exam_provider.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:folio_kreta_api/providers/homework_provider.dart';
import 'package:folio_kreta_api/providers/message_provider.dart';
import 'package:folio_kreta_api/models/message.dart';
import 'package:folio_kreta_api/providers/note_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/api/providers/status_provider.dart';
import 'package:folio_kreta_api/providers/timetable_provider.dart';
import 'package:folio_kreta_api/models/week.dart';
import 'package:folio_mobile_ui/pages/home/large_side_column.dart';
import 'package:folio_mobile_ui/screens/navigation/large_layout.dart';
import 'package:folio_mobile_ui/screens/onboarding/live_tour.dart';
import 'package:folio_mobile_ui/common/empty.dart';
import 'package:folio_mobile_ui/common/filter_bar.dart';
import 'package:folio_mobile_ui/common/widgets/update/update_dialog.dart';
import 'package:folio_mobile_ui/common/widgets/update/update_tile.dart';
import 'package:folio_mobile_ui/pages/home/live_card/live_card.dart';
import 'package:folio_mobile_ui/screens/navigation/navigation_screen.dart';
import 'package:flutter/material.dart';
import 'package:folio_mobile_ui/common/account_swipe_avatar.dart';
import 'package:folio_mobile_ui/common/ink_stroke.dart';
import 'package:folio_mobile_ui/common/ink_motion.dart';
import 'package:folio_mobile_ui/common/haptic.dart';
import 'package:provider/provider.dart';

import 'home_page.i18n.dart';

import 'package:folio/ui/date_widget.dart';
import 'package:folio/ui/filter/widgets.dart';
import 'package:folio/ui/filter/list_motion.dart';
import 'package:folio/ui/filter/sort.dart';
import 'package:folio_mobile_ui/common/glass_backdrop.dart';
import 'package:folio/theme/glass.dart';

// import 'package:dropdown_button2/dropdown_button2.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  HomePageState createState() => HomePageState();
}

class HomePageState extends State<HomePage> with TickerProviderStateMixin {
  late TabController _tabController;
  late UserProvider user;
  late SettingsProvider settings;
  late UpdateProvider updateProvider;
  late StatusProvider statusProvider;
  late GradeProvider gradeProvider;
  late TimetableProvider timetableProvider;
  late MessageProvider messageProvider;
  late AbsenceProvider absenceProvider;
  late HomeworkProvider homeworkProvider;
  late ExamProvider examProvider;
  late NoteProvider noteProvider;
  late EventProvider eventProvider;

  late PageController _pageController;
  ConfettiController? _confettiController;
  late LiveCardProvider _liveCard;
  late AnimationController _liveCardAnimation;
  bool? _lastLiveCardShow;

  late String greeting;
  late String firstName;

  late List<String> listOrder;
  static const pageCount = 6;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: pageCount, vsync: this);
    _pageController = PageController();
    user = Provider.of<UserProvider>(context, listen: false);
    _liveCard = Provider.of<LiveCardProvider>(context, listen: false);
    _liveCardAnimation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _liveCardAnimation.animateTo(
      _liveCard.show ? 1.0 : 0.0,
      duration: Duration.zero,
    );

    listOrder = List.generate(pageCount, (index) => "$index");

    NameDay.load().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    // _filterController.dispose();
    _pageController.dispose();
    _tabController.dispose();
    _confettiController?.dispose();
    _liveCardAnimation.dispose();

    super.dispose();
  }

  /// Confetti once per app start, and only on the first start of the day.
  void _celebrate(Duration duration) {
    if (!(NavigationScreen.of(context)?.init("confetti") ?? false)) return;
    confettiAllowedToday().then((allowed) {
      if (!allowed || !mounted) return;
      setState(
        () => _confettiController = ConfettiController(duration: duration),
      );
      Future.delayed(const Duration(seconds: 1))
          .then((value) => mounted ? _confettiController?.play() : null);
    });
  }

  /// A stable number per account (String.hashCode is not promised to be
  /// the same between runs).
  int _seed(String s) =>
      s.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x3fffffff);

  /// On birthdays/name days with lessons, replaces the date line.
  String? greetingSub;

  bool _hasLessonsToday(DateTime now) =>
      Provider.of<TimetableProvider>(context, listen: false)
          .getWeek(Week.current())
          ?.any(
            (l) =>
                l.date.year == now.year &&
                l.date.month == now.month &&
                l.date.day == now.day,
          ) ??
      false;

  /// Whose data a parent sees; the school or the parent too, when another
  /// login shows the same name.
  String _childLine() {
    if (settings.presentationMode) return "János";
    final u = user.user!;
    final given = u.nickname.trim().isNotEmpty
        ? u.nickname.trim()
        : u.name.trim().split(RegExp(r"\s+")).skip(1).join(" ");
    return withHint(
        given.isEmpty ? u.displayName : given, u, user.getUsers());
  }

  void setGreeting() {
    DateTime now = DateTime.now();
    final isParent = user.user?.role == Role.parent;
    if (!settings.presentationMode) {
      firstName = user.user?.greetingFirstName ?? "?";
    } else {
      firstName = "János";
    }

    bool customWelcome = false;
    greetingSub = null;

    if (now.isBefore(DateTime(now.year, DateTime.august, 31)) &&
        now.isAfter(DateTime(now.year, DateTime.june, 14))) {
      greeting = "goodrest";

      _celebrate(const Duration(seconds: 1));
    } else if (!isParent &&
        now.month == user.student?.birth.month &&
        now.day == user.student?.birth.day) {
      greeting = "happybirthday";
      final age = now.year - user.student!.birth.year;
      if (age > 0 && age < 100) {
        greeting = Localization("happybirthday_age".i18n)
            .fill([age, firstName]);
        customWelcome = true;
      }
      if (_hasLessonsToday(now)) greetingSub = "noschoolruin".i18n;

      _celebrate(const Duration(seconds: 3));
    } else if (!settings.presentationMode &&
        !isParent &&
        NameDay.isNameDay((user.displayName ?? "").split(" ").skip(1), now)) {
      greeting = "happynameday";
      if (_hasLessonsToday(now)) greetingSub = "noschoolruin".i18n;
      _celebrate(const Duration(seconds: 2));
    } else if (now.month == DateTime.october &&
        now.day == 26 &&
        now.year > 2026) {
      final age = now.year - 2026;
      greeting = Localization("folioopen".i18n).fill([age]);
      customWelcome = true;

      _celebrate(const Duration(seconds: 3));
    } else if (now.month == DateTime.december &&
        now.day >= 24 &&
        now.day <= 26) {
      greeting = "merryxmas";
    } else if (now.month == DateTime.january && now.day == 1) {
      greeting = "happynewyear";
    } else if (settings.welcomeMessage.replaceAll(' ', '') != '') {
      greeting = settings.welcomeMessage;
      greeting = fillWelcome(settings.welcomeMessage, firstName);

      customWelcome = true;
    } else {
      greeting = pickGreeting(
        now: now,
        seed: _seed(user.user?.id ?? firstName),
        parent: isParent,
        lessonsToday: _hasLessonsToday(now),
      );
    }

    greeting = customWelcome
        ? greeting
        : Localization(greeting.i18n).fill([firstName]);
  }

  int _upcomingExamCount(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return Provider.of<ExamProvider>(context).exams
        .where((e) => !e.writeDate.isBefore(today))
        .length;
  }

  // Homework still to do: deadline today or later.
  int _openHomeworkCount(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return Provider.of<HomeworkProvider>(context).homework
        .where((h) => !h.deadline.isBefore(today))
        .length;
  }

  // Only recent ones: old unread KRÉTA messages would keep the badge stuck.
  int _unreadMessageCount(BuildContext context) {
    final since = DateTime.now().subtract(const Duration(days: 30));
    return Provider.of<MessageProvider>(context).messages
        .where(
          (m) =>
              m.type == MessageType.inbox &&
              !m.seen &&
              !m.deleted &&
              m.date.isAfter(since),
        )
        .length;
  }

  // Ink line (Tinta's page signature) above the filter chips.
  PreferredSizeWidget _withInkStroke(FilterBar bar) => PreferredSize(
    preferredSize: Size.fromHeight(bar.preferredSize.height + _inkStrokeHeight),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const InkStroke(
          padding: EdgeInsets.fromLTRB(24.0, 0, 24.0, 4.0),
          motionKey: "home",
        ),
        LiveTour.target("home_feed", bar),
      ],
    ),
  );
  static const _inkStrokeHeight = 30.0;

  /// Filter chip with a small count badge (hidden when 0).
  Widget _countTab(BuildContext context, String label, int count) {
    if (count == 0) return Tab(text: label);
    final colorScheme = Theme.of(context).colorScheme;
    return Tab(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label),
          const SizedBox(width: 6.0),
          Container(
            constraints: const BoxConstraints(minWidth: 18.0),
            padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 1.0),
            decoration: BoxDecoration(
              color: colorScheme.secondary,
              borderRadius: BorderRadius.circular(9.0),
            ),
            child: Text(
              count > 99 ? "99+" : "$count",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.0,
                fontWeight: FontWeight.w700,
                color: colorScheme.onSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    user = Provider.of<UserProvider>(context);
    settings = Provider.of<SettingsProvider>(context);
    statusProvider = Provider.of<StatusProvider>(context, listen: false);
    updateProvider = Provider.of<UpdateProvider>(context);
    _liveCard = Provider.of<LiveCardProvider>(context);
    // Rebuild when synced data arrives; otherwise the visible list only
    // updated after switching tabs.
    Provider.of<GradeProvider>(context);
    Provider.of<HomeworkProvider>(context);
    Provider.of<AbsenceProvider>(context);
    Provider.of<NoteProvider>(context);
    Provider.of<EventProvider>(context);
    Provider.of<TimetableProvider>(context);
    gradeProvider = Provider.of<GradeProvider>(context);
    if (_liveCard.show != _lastLiveCardShow) {
      _lastLiveCardShow = _liveCard.show;
      _liveCardAnimation.animateTo(_liveCard.show ? 1.0 : 0.0);
    }

    setGreeting();
    return _withSideColumn(
      context,
      Scaffold(
        body: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 12.0),
              child: NestedScrollView(
                physics: const TintaScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                headerSliverBuilder: (context, _) => [
                  AnimatedBuilder(
                    animation: _liveCardAnimation,
                    builder: (context, child) {
                      final colorScheme = Theme.of(context).colorScheme;
                      final Color greetingColor =
                          Theme.of(context).textTheme.bodyMedium?.color ??
                          colorScheme.onSurface;
                      final Color dateColor = AppColors.of(context).text
                          .withValues(alpha: 0.55);

                      return SliverAppBar(
                        automaticallyImplyLeading: false,
                        backgroundColor: Theme.of(context)
                            .scaffoldBackgroundColor,
                        surfaceTintColor: Colors.transparent,
                        scrolledUnderElevation: 0.0,
                        shape: const RoundedRectangleBorder(),
                        centerTitle: false,
                        titleSpacing: 0.0,
                        // several accounts: swipe the picture to switch
                        actions: [
                          LiveTour.target(
                            "profile",
                            const AccountSwipeAvatar(),
                          ),
                        ],
                        // Welcome text
                        title: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Long greetings shrink to one line.
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  greeting,
                                  overflow: TextOverflow.fade,
                                  textAlign: TextAlign.start,
                                  style:
                                      Provider.of<SettingsProvider>(context)
                                                  .fontFamily !=
                                              '' &&
                                          Provider.of<SettingsProvider>(context)
                                              .titleOnlyFont
                                      ? GoogleFonts.getFont(
                                          Provider.of<SettingsProvider>(context)
                                              .fontFamily,
                                          textStyle: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 24.0,
                                            color: greetingColor,
                                          ),
                                        )
                                      : TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 24.0,
                                          color: greetingColor,
                                        ),
                                ),
                              ),
                              const SizedBox(height: 2.0),
                              Text(
                                greetingSub ??
                                    // Parents see whose data this is
                                    (user.user?.role == Role.parent
                                            ? "${_childLine()} · "
                                            : "") +
                                        DateFormat(
                                          'EEEE, MMM d',
                                          I18n.locale.countryCode,
                                        ).format(DateTime.now()).capital() +
                                        (I18n.locale.languageCode == "hu"
                                            ? "."
                                            : ""),
                                textAlign: TextAlign.start,
                                style: TextStyle(
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.w500,
                                  color: dateColor,
                                ),
                              ),
                            ],
                          ),
                        ),

                        expandedHeight:
                            _liveCardAnimation.value *
                            (_liveCard.currentState == LiveCardState.morning
                                ? 270.0
                                : (_liveCard.currentState ==
                                          LiveCardState.duringLesson
                                      ? (_liveCard
                                                    .currentLesson
                                                    ?.description
                                                    .isNotEmpty ==
                                                true
                                            ? 292.0
                                            : 268.0)
                                      : (_liveCard.currentState ==
                                                LiveCardState.duringBreak
                                            ? 268.0
                                            : (_liveCard.currentState ==
                                                      LiveCardState.summary
                                                  ? 260.0
                                                  : 184.0)))),

                        // Live Card
                        flexibleSpace: Stack(
                          fit: StackFit.expand,
                          children: [
                            // Üveg: frosted header, the list scrolls
                            // under it blurred (page bg is transparent)
                            if (isGlassTheme(context))
                              const GlassHeaderFill(screenTop: 12.0),
                            FlexibleSpaceBar(
                              background: Container(
                                color: Theme.of(context)
                                    .scaffoldBackgroundColor,
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    left: 24.0,
                                    right: 24.0,
                                    top:
                                        32.0 +
                                        MediaQuery.of(context).padding.top,
                                    bottom: 48.0,
                                  ),
                                  child: Transform.scale(
                                    scale: _liveCardAnimation.value,
                                    child: Opacity(
                                      opacity: _liveCardAnimation.value,
                                      child: const LiveCard(),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        shadowColor: Colors.black,
                        // Filter Bar
                        bottom: _withInkStroke(
                          FilterBar(
                            items: [
                              Tab(text: "All".i18n),
                              Tab(text: "Grades".i18n),
                              _countTab(
                                context,
                                "Exams".i18n,
                                _upcomingExamCount(context),
                              ),
                              _countTab(
                                context,
                                "Homework".i18n,
                                _openHomeworkCount(context),
                              ),
                              _countTab(
                                context,
                                "Messages".i18n,
                                _unreadMessageCount(context),
                              ),
                              Tab(text: "Absences".i18n),
                            ],
                            controller: _tabController,
                            disableFading: true,
                            pillStyle: true,
                            onTap: (i) async {
                              performHapticFeedback(settings.vibrate);
                              int selectedPage = _pageController.page!.round();

                              if (i == selectedPage) return;
                              if (_pageController.page?.roundToDouble() !=
                                  _pageController.page) {
                                _pageController.animateToPage(
                                  i,
                                  curve: Curves.easeIn,
                                  duration: kTabScrollDuration,
                                );
                                return;
                              }

                              // swap current page with target page
                              setState(() {
                                _pageController.jumpToPage(i);
                                String currentList = listOrder[selectedPage];
                                listOrder[selectedPage] = listOrder[i];
                                listOrder[i] = currentList;
                              });
                            },
                          ),
                        ),
                        pinned: true,
                        floating: false,
                        snap: false,
                      );
                    },
                  ),
                ],
                body: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: NotificationListener<ScrollNotification>(
                    onNotification: (notification) {
                      // from flutter source
                      if (notification is ScrollUpdateNotification &&
                          !_tabController.indexIsChanging) {
                        if ((_pageController.page! - _tabController.index)
                                .abs() >
                            1.0) {
                          _tabController.index = _pageController.page!.floor();
                        }
                        _tabController.offset =
                            (_pageController.page! - _tabController.index)
                                .clamp(-1.0, 1.0);
                      } else if (notification is ScrollEndNotification) {
                        _tabController.index = _pageController.page!.round();
                        if (!_tabController.indexIsChanging) {
                          _tabController.offset =
                              (_pageController.page! - _tabController.index)
                                  .clamp(-1.0, 1.0);
                        }
                      }
                      return false;
                    },
                    child: PageView.custom(
                      controller: _pageController,
                      childrenDelegate: SliverChildBuilderDelegate(
                        (BuildContext context, int index) {
                          return Builder(
                            key: ValueKey<String>(listOrder[index]),
                            builder: (context) {
                              // one category's broken data must not take
                              // down the whole home page: it just stays
                              // empty (as with the old FutureBuilder)
                              List<DateWidget> dateWidgets;
                              try {
                                dateWidgets = getFilterWidgetsNow(
                                  homeFilters[index],
                                  context: context,
                                );
                              } catch (e, st) {
                                FlutterError.reportError(
                                  FlutterErrorDetails(
                                    exception: e,
                                    stack: st,
                                    library: 'home filters',
                                  ),
                                );
                                dateWidgets = const [];
                              }
                              return Column(
                                children: [
                                  if (index == 0 && updateProvider.available)
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        24.0,
                                        4.0,
                                        24.0,
                                        4.0,
                                      ),
                                      child: UpdateTile(
                                        updateProvider.update!,
                                        padding: EdgeInsets.zero,
                                        onTap: () => UpdateDialog.show(
                                          context,
                                          updateProvider.update!,
                                        ),
                                      ),
                                    ),
                                  Expanded(
                                    child: TintaRefresh(
                                      onRefresh: () => syncAll(context),
                                      child: ImplicitlyAnimatedList<Widget>(
                                        items: [
                                          if (index == 0)
                                            const SizedBox(
                                              key: Key("\$premium"),
                                            ),
                                          ...sortDateWidgetsCached(
                                            context,
                                            slot: homeFilters[index],
                                            dateWidgets: dateWidgets,
                                            padding: EdgeInsets.zero,
                                          ),
                                          if (dateWidgets.isEmpty)
                                            Padding(
                                              key: const Key("\$empty"),
                                              padding: const EdgeInsets.only(
                                                top: 48.0,
                                              ),
                                              child: Empty(
                                                subtitle: "empty".i18n,
                                              ),
                                            ),
                                        ],
                                        itemBuilder: filterItemBuilder,
                                        spawnIsolate: false,
                                        insertDuration: ListMotion.duration,
                                        removeDuration: ListMotion.duration,
                                        updateDuration: ListMotion.duration,
                                        areItemsTheSame: (a, b) =>
                                            a.key == b.key,
                                        physics: const TintaScrollPhysics(
                                          parent:
                                              AlwaysScrollableScrollPhysics(),
                                        ),
                                        padding: EdgeInsets.only(
                                          left: 24.0,
                                          right: 24.0,
                                          bottom:
                                              MediaQuery.of(context)
                                                  .padding
                                                  .bottom +
                                              8.0,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          );
                        },
                        childCount: 5,
                        findChildIndexCallback: (Key key) {
                          final ValueKey<String> valueKey =
                              key as ValueKey<String>;
                          final String data = valueKey.value;
                          return listOrder.indexOf(data);
                        },
                      ),
                      physics: const PageScrollPhysics().applyTo(
                        const TintaScrollPhysics(),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // confetti 🎊
            if (_confettiController != null)
              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confettiController!,
                  blastDirectionality: BlastDirectionality.explosive,
                  emissionFrequency: 0.02,
                  numberOfParticles: 120,
                  maxBlastForce: 20,
                  minBlastForce: 10,
                  gravity: 0.3,
                  minimumSize: const Size(5, 5),
                  maximumSize: const Size(20, 20),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<Widget> filterViewBuilder(context, int activeData) async {
    final activeFilter = homeFilters[activeData];

    List<Widget> filterWidgets = sortDateWidgets(
      context,
      dateWidgets: await getFilterWidgets(activeFilter, context: context),
      showDivider: true,
    );

    return Padding(
      padding: const EdgeInsets.only(top: 12.0),
      child: TintaRefresh(
        color: Theme.of(context).colorScheme.secondary,
        onRefresh: () => syncAll(context),
        child: ListView.builder(
          padding: EdgeInsets.zero,
          physics: const TintaScrollPhysics(),
          itemBuilder: (context, index) {
            if (filterWidgets.isNotEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: filterWidgets[index],
              );
            } else {
              return Empty(subtitle: "empty".i18n);
            }
          },
          itemCount: max(filterWidgets.length, 1),
        ),
      ),
    );
  }
}

/// The everyday greeting key: different for each account (by [seed]), the
/// same all day long for one account. Time of day, Monday, Friday, a
/// lesson-free weekend and parents each add their own variants.
@visibleForTesting
String pickGreeting({
  required DateTime now,
  required int seed,
  required bool parent,
  required bool lessonsToday,
}) {
  final h = now.hour;
  final pool = <String>[];
  if (h >= 21 || h < 4) {
    pool.addAll(["goodnight", "gn_1", "gn_2"]);
  } else if (h >= 18) {
    pool.addAll(["goodevening", "ge_1", "ge_2", "ge_3"]);
  } else if (h >= 12) {
    pool.addAll(["goodafternoon", "ga_1", "ga_2", "ga_3"]);
  } else {
    pool.addAll(["goodmorning", "gm_1", "gm_2", "gm_3"]);
  }
  if (h >= 6 && h < 21) {
    final weekend = now.weekday >= DateTime.saturday;
    if (weekend && !lessonsToday) {
      pool.addAll(["gwe_0", "gwe_1", if (!parent) "gwe_2"]);
    } else if (now.weekday == DateTime.monday && h < 18) {
      pool.addAll(["gmon_0", "gmon_1"]);
    } else if (now.weekday == DateTime.friday) {
      pool.addAll(["gfri_0", "gfri_1"]);
    }
    if (parent) {
      pool.addAll(["gpar_0", "gpar_1", "gpar_2"]);
    } else if (!weekend || lessonsToday) {
      pool.addAll(List.generate(8, (i) => "fun_$i"));
    }
  }
  final day =
      DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/
      86400000;
  // mix day and account so neighbours get different texts
  final mixed = ((day * 2654435761) ^ (seed * 40503)) & 0x7fffffff;
  return pool[mixed % pool.length];
}

/// Tablet held sideways: the feed stays on the left, [LargeSideColumn] goes
/// on the right.
Widget _withSideColumn(BuildContext context, Widget page) {
  if (!useTwoColumns(context)) return page;
  return Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: page),
      const LargeSideColumn(),
    ],
  );
}
