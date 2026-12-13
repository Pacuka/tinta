import 'package:folio/helpers/notification_texts.dart';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/update_notifier.dart';
import 'package:folio/models/user.dart';
import 'package:folio_kreta_api/models/student.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/models/consulting_hour.dart';
import 'package:intl/date_symbol_data_local.dart';

Lesson lesson({
  String id = "L1",
  String status = "Naplozott",
  String? substitute,
  String room = "32",
}) =>
    Lesson.fromJson({
      "Uid": id,
      "Datum": "2026-11-02T00:00:00Z",
      "KezdetIdopont": "2026-11-02T08:00:00Z",
      "VegIdopont": "2026-11-02T08:45:00Z",
      "Oraszam": 1,
      "Allapot": {"Uid": "1", "Nev": status, "Leiras": status},
      "Tantargy": {"Uid": "S1", "Nev": "Matematika"},
      "TeremNeve": room,
      if (substitute != null) "HelyettesTanarNeve": substitute,
    });

void main() {
  group('nextLessonCheck', nextCheckTests);

  test('notification payload round trip', () {
    expect(notificationPayload("grade", "a:b"), "grade:a:b");
    expect(parseNotificationPayload("grade:a:b"), ("grade", "a:b"));
    expect(parseNotificationPayload(notificationPayload("timetable")),
        ("timetable", null));
  });
  test('continuous checks: every 5 minutes in the daytime only', () {
    final n = UpdateNotifier.nextContinuous;
    expect(n(DateTime(2026, 12, 14, 10, 0)), DateTime(2026, 12, 14, 10, 5));
    expect(n(DateTime(2026, 12, 14, 20, 50)), DateTime(2026, 12, 14, 20, 55));
    // 20:58 + 5 = 21:03, too late: tomorrow 06:00
    expect(n(DateTime(2026, 12, 14, 20, 58)), DateTime(2026, 12, 15, 6, 0));
    expect(n(DateTime(2026, 12, 14, 23, 30)), DateTime(2026, 12, 15, 6, 0));
    // after midnight: the same day 06:00
    expect(n(DateTime(2026, 12, 15, 2, 0)), DateTime(2026, 12, 15, 6, 0));
    expect(n(DateTime(2026, 12, 15, 5, 57)), DateTime(2026, 12, 15, 6, 2));
    // evening before the spring DST change: next morning, not two days on
    expect(n(DateTime(2027, 3, 27, 23, 40)), DateTime(2027, 3, 28, 6, 0));
  });

  test('payload of another account', () {
    final p = withAccount(notificationPayload("grade", "a:b"), "u-1");
    expect(p, "user=u-1;grade:a:b");
    expect(splitAccount(p), ("u-1", "grade:a:b"));
    expect(splitAccount("grade:a:b"), (null, "grade:a:b"));
    expect(splitAccount("timetable"), (null, "timetable"));
  });

  test('short name in front of a notification', () {
    User u(String name, [String nick = ""]) => User(
        id: "x", username: "", password: "", instituteCode: "", name: name,
        student: Student.fromJson(const {}), role: Role.parent, nickname: nick,
        accessToken: "", accessTokenExpire: DateTime(2000), refreshToken: "");
    expect(UpdateNotifier.shortName(u("Kovács Bence")), "Bence");
    expect(UpdateNotifier.shortName(u("Bence")), "Bence");
    expect(UpdateNotifier.shortName(u("Kovács Bence", "Benci")), "Benci");
  });
  final file = File('${Directory.systemTemp.path}/tinta_notify_test.json');

  test('first run records silently', () {
    final s = NotifyState.empty(file, firstRun: true);
    expect(s.add("grades", "g1"), isTrue);
    expect(s.add("grades", "g1"), isFalse);
    expect(s.lessonChange(lesson(status: "Elmaradt")), isNull);
  });

  test('lesson on an unknown day is just recorded', () {
    final s = NotifyState.empty(file);
    expect(s.lessonChange(lesson()), isNull);
  });

  test('cancellation, substitute and room change are reported', () {
    final s = NotifyState.empty(file);
    s.lessonChange(lesson());
    expect(s.lessonChange(lesson(status: "Elmaradt")),
        "Elmarad: Matematika");

    final s2 = NotifyState.empty(file);
    s2.lessonChange(lesson());
    expect(s2.lessonChange(lesson(substitute: "Kiss Anna")),
        "Helyettesítés: Matematika – Kiss Anna");

    final s3 = NotifyState.empty(file);
    s3.lessonChange(lesson());
    expect(s3.lessonChange(lesson(room: "Torna")),
        "Teremcsere: Matematika – Torna");
  });

  test('unchanged lesson is not reported twice', () {
    final s = NotifyState.empty(file);
    s.lessonChange(lesson());
    s.lessonChange(lesson(status: "Elmaradt"));
    expect(s.lessonChange(lesson(status: "Elmaradt")), isNull);
  });

  test('new cancelled lesson on a known day is reported', () {
    final s = NotifyState.empty(file);
    s.lessonChange(lesson(id: "L1"));
    expect(s.lessonChange(lesson(id: "L2", status: "Elmaradt")),
        "Elmarad: Matematika");
  });

  group('consultingNotes', () {
    setUpAll(() => initializeDateFormatting("hu"));

    ConsultingHour hour({bool mine = false, DateTime? start}) {
      final s = start ?? DateTime(2026, 11, 5, 16);
      return ConsultingHour(
        id: "FO1",
        teacherId: "TA",
        teacherName: "Kamu Tanár Anna",
        start: s,
        end: s.add(const Duration(hours: 1)),
        signupEnabled: true,
        room: "12",
        slots: [
          ConsultingSlot(
              id: "FO1-1",
              start: s.add(const Duration(minutes: 10)),
              end: s.add(const Duration(minutes: 20)),
              mine: mine),
        ],
      );
    }

    test('new consultation hour once', () {
      final s = NotifyState.empty(file)..ids["consulting"] = {};
      final now = DateTime(2026, 11, 1, 10);
      final first = consultingNotes([hour()], s, now, enabled: true);
      expect(first.length, 1);
      expect(first.single.$1, "Új fogadóóra: Kamu Tanár Anna");
      expect(first.single.$2, contains("16:00–17:00"));
      expect(consultingNotes([hour()], s, now, enabled: true), isEmpty);
    });

    test('morning reminder on the day of a booking', () {
      final s = NotifyState.empty(file);
      final h = hour(mine: true);
      s.add("consulting", h.id); // already announced
      expect(consultingNotes([h], s, DateTime(2026, 11, 5, 6), enabled: true),
          isEmpty);
      final notes =
          consultingNotes([h], s, DateTime(2026, 11, 5, 7, 30), enabled: true);
      expect(notes.single.$1, "Ma fogadóóra: Kamu Tanár Anna");
      expect(notes.single.$2, "16:10 · 12");
      expect(
          consultingNotes([h], s, DateTime(2026, 11, 5, 8), enabled: true),
          isEmpty);
    });

    test('no reminder after the slot started, nothing when disabled', () {
      final s = NotifyState.empty(file)..ids["consulting"] = {};
      final h = hour(mine: true);
      expect(
          consultingNotes([h], s, DateTime(2026, 11, 5, 16, 15), enabled: true)
              .where((n) => n.$1.startsWith("Ma ")),
          isEmpty);
      final s2 = NotifyState.empty(file);
      expect(consultingNotes([h], s2, DateTime(2026, 11, 5, 8), enabled: false),
          isEmpty);
    });

    test('past hours are recorded silently', () {
      final s = NotifyState.empty(file)..ids["consulting"] = {};
      expect(
          consultingNotes([hour(start: DateTime(2026, 10, 1, 16))], s,
              DateTime(2026, 11, 1), enabled: true),
          isEmpty);
    });

    test('I4: first run after the update records silently', () {
      final s = NotifyState.empty(file); // no "consulting" key yet
      expect(
          consultingNotes([hour()], s, DateTime(2026, 11, 1, 10),
              enabled: true),
          isEmpty);
      expect(s.ids["consulting"], contains("FO1"));
    });

    test('I4: far-away hours entering the 90-day window stay silent', () {
      final s = NotifyState.empty(file)..ids["consulting"] = {};
      expect(
          consultingNotes([hour(start: DateTime(2027, 1, 20, 16))], s,
              DateTime(2026, 11, 1, 10), enabled: true),
          isEmpty);
      expect(s.ids["consulting"], contains("FO1"));
    });

    test('hours already seen in the app are not announced', () {
      final s = NotifyState.empty(file)..ids["consulting"] = {};
      recordSeenInApp(s, consulting: ["FO1"]);
      expect(
          consultingNotes([hour()], s, DateTime(2026, 11, 1, 10),
              enabled: true),
          isEmpty);
    });
  });
}

Lesson lessonAt(DateTime start, {String status = "Naplozott", String subject = "Matematika"}) =>
    Lesson.fromJson({
      "Uid": "L${start.millisecondsSinceEpoch}",
      "Datum": DateTime(start.year, start.month, start.day).toIso8601String(),
      "KezdetIdopont": start.toIso8601String(),
      "VegIdopont": start.add(const Duration(minutes: 45)).toIso8601String(),
      "Oraszam": 1,
      "Allapot": {"Uid": "1", "Nev": status, "Leiras": status},
      "Tantargy": {"Uid": "S1", "Nev": subject},
      "TeremNeve": "32",
    });

void nextCheckTests() {
  final day = DateTime(2026, 11, 2);
  DateTime at(int h, int m) => day.add(Duration(hours: h, minutes: m));
  final lessons = [lessonAt(at(8, 0)), lessonAt(at(10, 0))];

  test('next check: before the lesson, for cancellations', () {
    expect(nextLessonCheck(lessons, at(7, 0)), at(7, 45));
  });
  test('next check: a quarter hour in, when attendance is taken', () {
    expect(nextLessonCheck(lessons, at(7, 50)), at(8, 15));
  });
  test('next check: right after the lesson, when grades come in', () {
    expect(nextLessonCheck(lessons, at(8, 20)), at(8, 48));
  });
  test('next check: none after the last lesson', () {
    expect(nextLessonCheck(lessons, at(11, 0)), isNull);
  });
  test('next check: cancelled lessons and free days are skipped', () {
    final odd = [
      lessonAt(at(8, 0), status: "Elmaradt"),
      lessonAt(at(9, 0), subject: ""),
    ];
    expect(nextLessonCheck(odd, at(7, 0)), isNull);
  });

  test('notification texts follow the app language', () {
    notifLang = notifLangOf("en");
    expect(nt("grade", [5, "Math"]), "New grade: 5 – Math");
    notifLang = notifLangOf("de");
    expect(nt("late", [4]), "Verspätung: 4 Min.");
    notifLang = notifLangOf("xx");
    expect(nt("substitute", ["Matek", "Kiss Anna"]),
        "Helyettesítés: Matek – Kiss Anna");
  });
}
