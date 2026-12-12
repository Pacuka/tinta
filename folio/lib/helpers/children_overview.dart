import 'dart:math';

import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/status_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/models/user.dart';
import 'package:folio_kreta_api/client/api.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_kreta_api/models/absence.dart';
import 'package:folio_kreta_api/models/exam.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/models/homework.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/models/message.dart';
import 'package:folio_kreta_api/models/week.dart';

/// One child's card on the parents' overview ("Gyermekek").
class ChildSummary {
  /// Today's real lessons (not cancelled, not empty), in order.
  final List<Lesson> today;

  /// The latest grades (newest first, at most 3).
  final List<Grade> recentGrades;

  /// Grades of the last 7 days.
  final int newGrades;

  /// Exams from today on (soonest first, at most 3).
  final List<Exam> exams;

  /// Homework not yet due.
  final int homework;

  final int unexcused;
  final int pending;
  final int unreadMessages;

  const ChildSummary({
    required this.today,
    required this.recentGrades,
    required this.newGrades,
    required this.exams,
    required this.homework,
    required this.unexcused,
    required this.pending,
    required this.unreadMessages,
  });

  /// Number of lessons today, and when the last one ends.
  DateTime? get dayEnd => today.isEmpty ? null : today.last.end;

  static ChildSummary of({
    required DateTime now,
    required List<Lesson> lessons,
    required List<Grade> grades,
    required List<Exam> exams,
    required List<Homework> homework,
    required List<Absence> absences,
    required List<Message> messages,
  }) {
    final day = DateTime(now.year, now.month, now.day);
    bool sameDay(DateTime d) =>
        d.year == day.year && d.month == day.month && d.day == day.day;

    final today = lessons
        .where((l) =>
            sameDay(l.date) &&
            l.subject.id != '' &&
            !l.isEmpty &&
            (l.status?.name != "Elmaradt" || l.substituteTeacher != null))
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));

    final real = grades
        .where((g) => g.type == GradeType.midYear && g.value.value > 0)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    final weekAgo = day.subtract(const Duration(days: 7));

    final upcoming = exams.where((e) => !e.writeDate.isBefore(day)).toList()
      ..sort((a, b) => a.writeDate.compareTo(b.writeDate));

    return ChildSummary(
      today: today,
      recentGrades: real.take(3).toList(),
      newGrades: real.where((g) => !g.date.isBefore(weekAgo)).length,
      exams: upcoming.take(3).toList(),
      homework: homework.where((h) => !h.deadline.isBefore(day)).length,
      unexcused:
          absences.where((a) => a.state == Justification.unexcused).length,
      pending: absences.where((a) => a.state == Justification.pending).length,
      unreadMessages: messages
          .where((m) => !m.isSeen && m.type == MessageType.inbox)
          .length,
    );
  }

  /// Reads one child's stored data (no network).
  static Future<ChildSummary> load(DatabaseProvider db, String userId) async {
    final q = db.userQuery;
    final week = Week.current();
    final lessons = (await q.getLessons(userId: userId))[week] ?? [];
    return of(
      now: DateTime.now(),
      lessons: lessons,
      grades: await q.getGrades(userId: userId),
      exams: await q.getExams(userId: userId),
      homework: await q.getHomework(userId: userId),
      absences: await q.getAbsences(userId: userId),
      messages: await q.getMessages(userId: userId),
    );
  }
}

/// Fetches the overview's data for the accounts that are NOT selected (the
/// selected one is synced by the app as usual): grades, exams, absences and
/// this week's timetable, one child after the other with a short random
/// pause, like a parent switching between the children by hand.
Future<void> refreshOtherChildren({
  required List<User> accounts,
  required String? selectedId,
  required SettingsProvider settings,
  required DatabaseProvider database,
}) async {
  final others = accounts.where((u) => u.id != selectedId && !u.isDemo);
  var first = true;
  for (final u in others) {
    if (!first) {
      await Future.delayed(
          Duration(milliseconds: 1500 + Random().nextInt(3000)));
    }
    first = false;
    try {
      await _refreshOne(u, settings, database);
    } catch (_) {
      // one child's error must not stop the others
    }
  }
}

Future<void> _refreshOne(
    User u, SettingsProvider settings, DatabaseProvider database) async {
  // Shares the User object with the app, so a token refresh is seen there.
  final p = UserProvider(settings: settings)
    ..addUser(u)
    ..selectQuietly(u.id);
  final k = KretaClient(
      settings: settings, user: p, database: database, status: StatusProvider());
  k.userAgent = settings.config.userAgent;
  if (u.accessTokenExpire.isBefore(DateTime.now())) {
    if (await k.refreshLogin() != 'success') return;
  }
  final iss = u.instituteCode;
  final store = database.userStore;

  final g = await k.getAPI(KretaAPI.grades(iss));
  if (g is List) {
    await store.storeGrades(g.cast<Map>().map(Grade.fromJson).toList(),
        userId: u.id);
  }
  final e = await k.getAPI(KretaAPI.exams(iss));
  if (e is List) {
    await store.storeExams(e.cast<Map>().map(Exam.fromJson).toList(),
        userId: u.id);
  }
  final a = await k.getAPI(KretaAPI.absences(iss));
  if (a is List) {
    await store.storeAbsences(a.cast<Map>().map(Absence.fromJson).toList(),
        userId: u.id);
  }
  final week = Week.current();
  final t = await k.getAPI(
      KretaAPI.timetable(iss, start: week.start, end: week.end));
  if (t is List) {
    final all = await database.userQuery.getLessons(userId: u.id);
    all[week] = t.cast<Map>().map(Lesson.fromJson).toList();
    await store.storeLessons(all, userId: u.id);
  }
}
