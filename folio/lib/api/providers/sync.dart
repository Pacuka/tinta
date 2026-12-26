// ignore_for_file: use_build_context_synchronously

import 'package:folio/utils/jwt.dart';
import 'package:folio/ui/filter/list_motion.dart';
import 'package:folio/models/user.dart';
import 'package:folio_kreta_api/providers/consulting_provider.dart';
import 'package:folio_kreta_api/providers/school_calendar_provider.dart';
import 'package:folio_kreta_api/providers/program_event_provider.dart';
import 'package:folio_kreta_api/providers/questionnaire_provider.dart';
import 'package:flutter/foundation.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/status_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio_kreta_api/client/api.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_kreta_api/models/student.dart';
import 'package:folio_kreta_api/models/week.dart';
import 'package:folio_kreta_api/providers/absence_provider.dart';
import 'package:folio_kreta_api/providers/event_provider.dart';
import 'package:folio_kreta_api/providers/exam_provider.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:folio_kreta_api/providers/homework_provider.dart';
import 'package:folio_kreta_api/providers/message_provider.dart';
import 'package:folio_kreta_api/providers/note_provider.dart';
import 'package:folio_kreta_api/providers/timetable_provider.dart';
import 'package:folio/api/providers/wear_extras.dart';
import 'package:folio/api/providers/wear_provider.dart';
import 'package:folio/helpers/home_widget_helper.dart';
import 'package:folio/helpers/update_notifier.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';


// Mutex
bool lock = false;

Future<void> syncAll(BuildContext context) async {
  if (lock) return Future.value();
  // Lock
  lock = true;
  ListMotion.syncStarted();
  try {
    // A hung or failed sync must never keep the lock, or the app silently
    // stops refreshing until restart.
    await _syncAll(context).timeout(const Duration(minutes: 2));
  } catch (error) {
    // ignore: avoid_print
    print("ERROR syncAll: $error");
  } finally {
    lock = false;
    ListMotion.syncEnded();
  }
}

Future<void> _syncAll(BuildContext context) async {

  // ignore: avoid_print
  print("INFO Syncing all");

  UserProvider user = Provider.of<UserProvider>(context, listen: false);

  // Demo mode: load demo data into providers without API calls
  if (user.isDemo) {
    await Future.wait([
      Provider.of<GradeProvider>(context, listen: false).fetch(),
      Provider.of<TimetableProvider>(context, listen: false)
          .fetch(week: Week.current()),
      Provider.of<ExamProvider>(context, listen: false).fetch(),
      Provider.of<HomeworkProvider>(context, listen: false)
          .fetch(from: DateTime.now().subtract(const Duration(days: 30))),
      Provider.of<MessageProvider>(context, listen: false).fetchAll(),
      Provider.of<NoteProvider>(context, listen: false).fetch(),
      Provider.of<EventProvider>(context, listen: false).fetch(),
      Provider.of<AbsenceProvider>(context, listen: false).fetch(),
    ]);
    if (context.mounted) {
      HomeWidgetHelper.save(Provider.of<WearProvider>(context, listen: false)
          .timetableJson(context),
          breaks: HomeWidgetHelper.breaksJson(
              Provider.of<SchoolCalendarProvider>(context, listen: false)
                  .items));
    }
    return Future.value();
  }

  StatusProvider statusProvider =
      Provider.of<StatusProvider>(context, listen: false);

  // Validate user and token before launching parallel API calls.
  // This avoids every parallel task getting a 401 + 1.5 s retry penalty.
  if (user.user == null) {
    Navigator.of(context).pushNamedAndRemoveUntil("login", (_) => false);
    return Future.value();
  }

  if (user.user!.accessToken.replaceAll(" ", "") == "") {
    String uid = user.user!.id;
    user.removeUser(uid);
    await Provider.of<DatabaseProvider>(context, listen: false)
        .store
        .removeUser(uid);
    Navigator.of(context).pushNamedAndRemoveUntil("login", (_) => false);
    return;
  }

  if (user.user!.accessTokenExpire.isBefore(DateTime.now())) {
    String authRes = await Provider.of<KretaClient>(context, listen: false)
            .refreshLogin() ??
        '';
    if (authRes != 'success') {
      if (kDebugMode) print('ERROR: failed to refresh login');
      return Future.value();
    } else {
      if (kDebugMode) print('INFO: access token refreshed');
    }
  } else {
    if (kDebugMode) print('INFO: access token is not expired');
  }

  List<Future<void>> tasks = [];
  int taski = 0;

  Future<void> syncStatus(Future<void> future) async {
    await future.onError((error, stackTrace) => null);
    taski++;
    statusProvider.triggerSync(current: taski, max: tasks.length);
  }

  tasks = [
    syncStatus(Provider.of<GradeProvider>(context, listen: false).fetch()),
    syncStatus(() async {
      final timetable = Provider.of<TimetableProvider>(context, listen: false);
      try {
        await timetable.fetch(week: Week.current());
      } finally {
        // Needed by the widget's and the watch's next school day, its failure
        // changes nothing here.
        final now = DateTime.now();
        final lessons = timetable.getWeek(Week.current()) ?? const [];
        await fetchNextWeekIfNeeded(now, (week) => timetable.fetch(week: week),
            weekOver: !lessons
                .any((l) => l.subject.name.isNotEmpty && l.end.isAfter(now)));
      }
    }()),
    syncStatus(Provider.of<ExamProvider>(context, listen: false).fetch()),
    syncStatus(Provider.of<HomeworkProvider>(context, listen: false)
        .fetch(from: DateTime.now().subtract(const Duration(days: 30)))),
    syncStatus(Provider.of<MessageProvider>(context, listen: false).fetchAll()),
    syncStatus(Provider.of<MessageProvider>(context, listen: false)
        .fetchAllRecipients()),
    syncStatus(Provider.of<NoteProvider>(context, listen: false).fetch()),
    syncStatus(Provider.of<EventProvider>(context, listen: false).fetch()),
    syncStatus(Provider.of<AbsenceProvider>(context, listen: false).fetch()),
    if (user.user?.role == Role.parent)
      syncStatus(
          Provider.of<ConsultingProvider>(context, listen: false).fetch()),
    syncStatus(
        Provider.of<SchoolCalendarProvider>(context, listen: false).fetch()),
    syncStatus(
        Provider.of<ProgramEventProvider>(context, listen: false).fetch()),
    syncStatus(Provider.of<SchoolInfoProvider>(context, listen: false).fetch()),

    // Sync student
    syncStatus(() async {
      if (user.user == null) return;
      final studentJson = await Provider.of<KretaClient>(context, listen: false)
          .getAPI(KretaAPI.student(user.instituteCode!));
      // An error answer must not overwrite the saved name and profile.
      final student = Student.tryParse(studentJson);
      if (student == null) return;

      user.user?.name = student.name;
      user.user?.student = student;

      // Parent accounts: the guardian's first name for the home greeting
      if (user.user?.role == Role.parent) {
        user.user?.parentFirstName = parentFirstNameFromFullName(
            JwtUtils.decodeJwt(user.user!.accessToken)?["name"]);
      }

      // Store user
      await Provider.of<DatabaseProvider>(context, listen: false)
          .store
          .storeUser(user.user!);
      user.refresh();
    }()),
  ];

  return Future.wait(tasks).then((_) {
    // What the app now shows needs no notification later.
    try {
      final week = Provider.of<TimetableProvider>(context, listen: false)
          .getWeek(Week.current());
      UpdateNotifier.markSeenInApp(
        userId: user.user!.id,
        grades: Provider.of<GradeProvider>(context, listen: false)
            .grades
            .map((g) => g.id),
        exams: Provider.of<ExamProvider>(context, listen: false)
            .exams
            .map((e) => e.id),
        absences: Provider.of<AbsenceProvider>(context, listen: false)
            .absences
            .map((a) => a.id),
        messages: Provider.of<MessageProvider>(context, listen: false)
            .messages
            .map((m) => "${m.id}"),
        notes: Provider.of<NoteProvider>(context, listen: false)
            .notes
            .map((n) => n.id),
        homework: Provider.of<HomeworkProvider>(context, listen: false)
            .homework
            .map((h) => h.id),
        consulting: Provider.of<ConsultingProvider>(context, listen: false)
            .hours
            .map((h) => h.id),
        lessons: week ?? const [],
      );
    } catch (_) {}
    // Home/lock screen widget: today's and next lessons.
    try {
      HomeWidgetHelper.save(
          Provider.of<WearProvider>(context, listen: false).timetableJson(context),
          breaks: HomeWidgetHelper.breaksJson(
              Provider.of<SchoolCalendarProvider>(context, listen: false)
                  .items));
    } catch (_) {}
    // Push fresh data to the paired WearOS watch (no-op if not paired/enabled)
    try {
      Provider.of<WearProvider>(context, listen: false).syncToWatch(context);
    } catch (_) {}
  });
}
