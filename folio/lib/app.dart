/*
    Folio, the unofficial client for e-Kréta
    Copyright (C) 2025  Folio team

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU Affero General Public License as
    published by the Free Software Foundation, either version 3 of the
    License, or (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU Affero General Public License for more details.

    You should have received a copy of the GNU Affero General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.
*/

// ignore_for_file: deprecated_member_use

import 'package:tinta_push/tinta_push.dart';
import 'dart:io';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:folio/api/providers/live_card_provider.dart';
import 'package:folio/api/providers/news_provider.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/self_note_provider.dart';
import 'package:folio/api/providers/homework_done_provider.dart';
import 'package:folio/api/providers/status_provider.dart';
import 'package:folio/providers/third_party_provider.dart';
import 'package:folio/theme/observer.dart';
import 'package:folio/theme/theme.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio/helpers/update_notifier.dart';
import 'package:folio/helpers/calendar_sync.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:folio/providers/goal_provider.dart';
import 'package:folio_kreta_api/providers/share_provider.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:folio/ui/tinta_scroll_physics.dart';
import 'package:folio/helpers/home_widget_helper.dart';
import 'package:folio_mobile_ui/common/frozen_glass.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:i18n_extension/i18n_extension.dart';
import 'package:material_color_utilities/palettes/core_palette.dart';
import 'package:provider/provider.dart';

// Mobile UI
import 'package:folio_mobile_ui/common/system_chrome.dart' as mobile;
import 'package:folio_mobile_ui/screens/login/login_route.dart' as mobile;
import 'package:folio_mobile_ui/screens/login/login_screen.dart' as mobile;
import 'package:folio_mobile_ui/screens/navigation/navigation_screen.dart'
    as mobile;
import 'package:folio_mobile_ui/screens/settings/settings_route.dart' as mobile;
import 'package:folio_mobile_ui/screens/settings/settings_screen.dart'
    as mobile;

// Providers
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/accent.dart';
import 'package:folio_kreta_api/providers/absence_provider.dart';
import 'package:folio_kreta_api/providers/event_provider.dart';
import 'package:folio_kreta_api/providers/exam_provider.dart';
import 'package:folio_kreta_api/providers/homework_provider.dart';
import 'package:folio_kreta_api/providers/message_provider.dart';
import 'package:folio_kreta_api/providers/case_provider.dart';
import 'package:folio_kreta_api/providers/consulting_provider.dart';
import 'package:folio_kreta_api/providers/school_calendar_provider.dart';
import 'package:folio_kreta_api/providers/program_event_provider.dart';
import 'package:folio_kreta_api/providers/questionnaire_provider.dart';
import 'package:folio_kreta_api/providers/note_provider.dart';
import 'package:folio_kreta_api/providers/timetable_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/api/providers/update_provider.dart';
import 'package:folio/api/providers/wear_provider.dart';
import 'package:folio_mobile_ui/pages/grades/calculator/grade_calculator_provider.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:folio/helpers/reduce_transparency.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

class App extends StatefulWidget {
  final SettingsProvider settings;
  final UserProvider user;
  final DatabaseProvider database;

  const App(
      {super.key,
      required this.database,
      required this.settings,
      required this.user});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final Future<CorePalette?> _paletteFuture;

  @override
  void initState() {
    super.initState();
    _paletteFuture = DynamicColorPlugin.getCorePalette();
  }

  @override
  Widget build(BuildContext context) {
    final settings = widget.settings;
    final user = widget.user;
    final database = widget.database;

    mobile.setSystemChrome(context);

    // Set high refresh mode #28
    if (Platform.isAndroid) {
      try {
        FlutterDisplayMode.setHighRefreshRate();
      } catch (e) {
        // Ignore error if display mode fails
      }
    }

    CorePalette? corePalette;

    final status = StatusProvider();
    final kreta = KretaClient(
        user: user, settings: settings, database: database, status: status);
    final timetable =
        TimetableProvider(user: user, database: database, kreta: kreta,
            onLessonsChanged: (lessons) {
      if (user.isDemo) return;
      CalendarSync.sync(settings, lessons);
      // Renames and hidden lessons reach the home screen widget right away,
      // not only after the next sync. Empty = nothing loaded yet: keep it.
      final json = WearProvider.lessonsJson(lessons);
      if (json != '[]') HomeWidgetHelper.save(json);
    });
    UpdateNotifier.attach(kreta: kreta, user: user, settings: settings);
    // Firebase build only: a push message triggers the same check as the
    // timed background run. No-op in the F-Droid build.
    TintaPush.init(onPush: UpdateNotifier.onBackgroundEvent);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Tinta: no config from the Firka server; the KRÉTA user agent is
      // built locally (Config.initDeviceUserAgent).
    });

    return MultiProvider(
      providers: [
        // folio providers
        ChangeNotifierProvider<SettingsProvider>(create: (_) => settings),
        ChangeNotifierProvider<UserProvider>(create: (_) => user),
        ChangeNotifierProvider<StatusProvider>(create: (_) => status),
        Provider<KretaClient>(create: (_) => kreta),
        Provider<DatabaseProvider>(create: (context) => database),
        ChangeNotifierProvider<ThemeModeObserver>(
          create: (context) => ThemeModeObserver(
            initialTheme: settings.theme,
          ),
        ),
        ChangeNotifierProvider<NewsProvider>(
          create: (context) => NewsProvider(context: context),
        ),
        ChangeNotifierProvider<UpdateProvider>(
          create: (context) => UpdateProvider(context: context),
        ),
        // user data (kreten) providers
        ChangeNotifierProvider<GradeProvider>(
          create: (_) => GradeProvider(
            settings: settings,
            user: user,
            database: database,
            kreta: kreta,
          ),
        ),
        ChangeNotifierProvider<TimetableProvider>(create: (_) => timetable),
        ChangeNotifierProvider<ExamProvider>(
          create: (context) => ExamProvider(context: context),
        ),
        ChangeNotifierProvider<HomeworkProvider>(
          create: (context) => HomeworkProvider(
            context: context,
            database: database,
            user: user,
          ),
        ),
        ChangeNotifierProvider<MessageProvider>(
          create: (context) => MessageProvider(context: context),
        ),
        ChangeNotifierProvider<CaseProvider>(
          create: (context) => CaseProvider(context: context),
        ),
        ChangeNotifierProvider<ConsultingProvider>(
          create: (context) => ConsultingProvider(context: context)..restore(),
        ),
        ChangeNotifierProvider<SchoolCalendarProvider>(
          create: (context) =>
              SchoolCalendarProvider(context: context)..restore(),
        ),
        ChangeNotifierProvider<ProgramEventProvider>(
          create: (context) =>
              ProgramEventProvider(context: context)..restore(),
        ),
        ChangeNotifierProvider<SchoolInfoProvider>(
          create: (context) => SchoolInfoProvider(context: context)..restore(),
        ),
        ChangeNotifierProvider<NoteProvider>(
          create: (context) => NoteProvider(context: context),
        ),
        ChangeNotifierProvider<EventProvider>(
          create: (context) => EventProvider(context: context),
        ),
        ChangeNotifierProvider<AbsenceProvider>(
          create: (context) => AbsenceProvider(context: context),
        ),

        // other providers
        ChangeNotifierProvider<GradeCalculatorProvider>(
          create: (_) => GradeCalculatorProvider(
            settings: settings,
            user: user,
            database: database,
            kreta: kreta,
          ),
        ),
        ChangeNotifierProvider<LiveCardProvider>(
          create: (_) => LiveCardProvider(
            timetable: timetable,
            settings: settings,
          ),
        ),
        ChangeNotifierProvider<GoalProvider>(
          create: (_) => GoalProvider(
            database: database,
            user: user,
          ),
        ),
        ChangeNotifierProvider<ShareProvider>(
          create: (_) => ShareProvider(
            user: user,
          ),
        ),
        ChangeNotifierProvider<SelfNoteProvider>(
          create: (context) => SelfNoteProvider(context: context),
        ),
        ChangeNotifierProvider<HomeworkDoneProvider>(
          create: (_) => HomeworkDoneProvider.fromDatabase(
            user: user,
            database: database,
          ),
        ),

        // WearOS sync
        ChangeNotifierProvider<WearProvider>(
          create: (_) => WearProvider(),
        ),

        // third party providers
        ChangeNotifierProvider<ThirdPartyProvider>(
          create: (context) => ThirdPartyProvider(),
        ),
      ],
      child: Consumer<ThemeModeObserver>(
        builder: (context, themeMode, child) {
          return FutureBuilder<CorePalette?>(
            future: _paletteFuture,
            builder: (context, snapshot) {
              final systemPalette = snapshot.data;
              final seedColor = settings.accentColor == AccentColor.adaptive
                  ? settings.adaptiveSeedColor
                  : null;
              corePalette = seedColor != null
                  ? CorePalette.of(seedColor.value)
                  : systemPalette;
              return MaterialApp(
                // capped iOS bounce, see TintaScrollPhysics
                scrollBehavior: const TintaScrollBehavior(),
                builder: (context, child) {
                  // The home/lock screen widget follows the app's theme.
                  HomeWidgetHelper.saveColors(Theme.of(context));
                  // Follow the system font size, but cap it so layouts hold.
                  final textScaler = MediaQuery.of(context)
                      .textScaler
                      .clamp(maxScaleFactor: 1.3);

                  // Wide screens (unfolded Fold, tablet): keep a phone-width
                  // column in the middle instead of stretching every page.
                  const maxWidth = 640.0;
                  final mq = MediaQuery.of(context);
                  // A phone turned sideways (full-screen timetable) is not a
                  // wide screen: only tablets / unfolded Folds get the column.
                  final wide = mq.size.width > maxWidth &&
                      mq.size.shortestSide >= 600;

                  Widget app = MediaQuery(
                    data: mq.copyWith(
                      textScaler: textScaler,
                      size: wide ? Size(maxWidth, mq.size.height) : null,
                    ),
                    child: child ??
                        const Scaffold(
                          backgroundColor: Colors.red,
                          body: Center(
                              child: Text("Route error - child is null",
                                  style: TextStyle(color: Colors.white))),
                        ),
                  );
                  if (wide) {
                    // A slightly darker frame, so the column reads as intended.
                    app = ColoredBox(
                      color: Theme.of(context).colorScheme.surfaceContainerHigh,
                      child: Center(
                        child: SizedBox(width: maxWidth, child: app),
                      ),
                    );
                  }

                  // every Üveg sheet/dialog photographs this once on open
                  app = FrozenBackdrop.wrapApp(app);

                  return I18n(
                    initialLocale: Locale(
                        settings.language, settings.language.toUpperCase()),
                    // (No own intro animation: the system splash is enough,
                    // a second logo only delayed the start.)
                    // iOS "Reduce Transparency" → solid glass; null lets
                    // the package read the system flags itself.
                    child: ValueListenableBuilder<bool>(
                      valueListenable: ReduceTransparency.enabled,
                      builder: (context, reduce, _) => GlassAccessibilityScope(
                        reduceTransparency: reduce ? true : null,
                        child: app,
                      ),
                    ),
                  );
                },
                title: "Tinta",
                debugShowCheckedModeBanner: false,
                theme: AppTheme.lightTheme(context, palette: corePalette),
                darkTheme: AppTheme.darkTheme(context, palette: corePalette),
                themeMode: themeMode.themeMode,
                localizationsDelegates: const [
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: const [
                  Locale('en', 'EN'),
                  Locale('hu', 'HU'),
                  Locale('de', 'DE'),
                ],
                localeListResolutionCallback: (locales, supported) {
                  Locale locale = const Locale('hu', 'HU');

                  for (var loc in locales ?? []) {
                    if (supported.contains(loc)) {
                      locale = loc;
                      break;
                    }
                  }

                  return locale;
                },
                onGenerateRoute: (settings) => rootNavigator(settings),
                initialRoute:
                    (user.getUsers().isNotEmpty) ? "navigation" : "login",
              );
            },
          );
        },
      ),
    );
  }

  Route? rootNavigator(RouteSettings route) {
    if (kIsWeb) {
      return null;
      // switch (route.name) {
      //   case "login_back":
      //     return CupertinoPageRoute(
      //         builder: (context) => const desktop.LoginScreen(back: true));
      //   case "login":
      //     return _rootRoute(const desktop.LoginScreen());
      //   case "navigation":
      //     return _rootRoute(const desktop.NavigationScreen());
      //   case "login_to_navigation":
      //     return desktop.loginRoute(const desktop.NavigationScreen());
      // }
    } else if (Platform.isAndroid || Platform.isIOS) {
      switch (route.name) {
        case "login_back":
          return CupertinoPageRoute(
              builder: (context) => const mobile.LoginScreen(back: true));
        case "login":
          return _rootRoute(const mobile.LoginScreen());
        case "navigation":
          return _rootRoute(const mobile.NavigationScreen());
        case "login_to_navigation":
          return mobile.loginRoute(const mobile.NavigationScreen());
        case "settings":
          return mobile.settingsRoute(const mobile.SettingsScreen());
      }
    } else if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      return null;
      // switch (route.name) {
      //   case "login_back":
      //     return CupertinoPageRoute(
      //         builder: (context) => const desktop.LoginScreen(back: true));
      //   case "login":
      //     return _rootRoute(const desktop.LoginScreen());
      //   case "navigation":
      //     return _rootRoute(const desktop.NavigationScreen());
      //   case "login_to_navigation":
      //     return desktop.loginRoute(const desktop.NavigationScreen());
      // }
    }
    return null;
  }

  Route _rootRoute(Widget widget) {
    return PageRouteBuilder(pageBuilder: (context, _, __) => widget);
  }
}
