import 'package:device_calendar_plus/device_calendar_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:folio/helpers/notification_texts.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/utils/format.dart';
import 'package:folio_kreta_api/models/lesson.dart';

/// One lesson as it should appear in the phone's calendar.
@immutable
class CalendarLesson {
  final String title;
  final DateTime start;
  final DateTime end;
  final String location;
  final String description;

  const CalendarLesson({
    required this.title,
    required this.start,
    required this.end,
    required this.location,
    required this.description,
  });

  /// Same key = same event, nothing to change in the calendar.
  String get key =>
      "$title|${start.millisecondsSinceEpoch}|${end.millisecondsSinceEpoch}|$location|$description";
}

/// Turns the timetable into calendar entries. Empty slots and cancelled
/// lessons are left out; a substitute teacher is shown instead of the usual
/// one. Uses the user's own subject and room names.
List<CalendarLesson> calendarLessons(Iterable<Lesson> lessons) {
  final out = <CalendarLesson>[];
  final seen = <String>{};
  for (final l in lessons) {
    if (l.isEmpty || l.subject.id.isEmpty) continue;
    if (l.status?.name == "Elmaradt") continue;
    if (!l.end.isAfter(l.start)) continue;
    final teacher = (l.substituteTeacher?.isRenamed ?? false)
        ? l.substituteTeacher!.renamedTo!
        : l.substituteTeacher?.name ??
            (l.teacher.renamedTo ?? l.teacher.name);
    final e = CalendarLesson(
      title: l.subject.renamedTo ?? l.subject.name.capital(),
      start: l.start,
      end: l.end,
      location: l.room.trim(),
      description: [
        if (l.lessonIndex.isNotEmpty) nt("lesson_no", [l.lessonIndex]),
        if (teacher.trim().isNotEmpty) teacher.trim(),
        if (l.substituteTeacher != null) nt("substitution"),
      ].join(" · "),
    );
    if (seen.add(e.key)) out.add(e);
  }
  return out;
}

/// Which existing calendar to write into: the saved id if it still exists,
/// otherwise the first writable one called [name]. null = create a new one.
String? pickCalendarId(
  List<({String id, String name, bool readOnly})> calendars, {
  required String saved,
  required String name,
}) {
  if (saved.isNotEmpty && calendars.any((c) => c.id == saved)) return saved;
  for (final c in calendars) {
    if (c.name == name && !c.readOnly) return c.id;
  }
  return null;
}

/// Keeps a separate "Tinta órarend" calendar on the phone in step with the
/// timetable. Off by default; the user's own calendars are never touched.
class CalendarSync {
  static const calendarName = "Tinta órarend";
  static bool _running = false;

  static DeviceCalendar get _cal => DeviceCalendar.instance;

  /// Asks for calendar access and creates the calendar. Returns false if the
  /// user said no.
  static Future<bool> enable(SettingsProvider settings) async {
    final status = await _cal.requestPermissions();
    if (status != CalendarPermissionStatus.granted) return false;
    final id = await _ensureCalendar(settings);
    await settings.update(calendarSync: true, calendarSyncId: id);
    return true;
  }

  /// Turns sync off and deletes the whole Tinta calendar.
  static Future<void> disable(SettingsProvider settings) async {
    final id = settings.calendarSyncId;
    await settings.update(calendarSync: false, calendarSyncId: '');
    if (id.isEmpty) return;
    try {
      await _cal.deleteCalendar(id);
    } catch (e) {
      debugPrint("CalendarSync: delete failed: $e");
    }
  }

  /// Writes [lessons] into the Tinta calendar: within the days they cover,
  /// stale entries are removed and new ones added; unchanged ones stay.
  static Future<void> sync(
      SettingsProvider settings, Iterable<Lesson> lessons) async {
    if (!settings.calendarSync || _running) return;
    _running = true;
    try {
      final status = await _cal.hasPermissions();
      if (status != CalendarPermissionStatus.granted) return;

      notifLang = notifLangOf(settings.language);
      final wanted = calendarLessons(lessons);
      if (wanted.isEmpty) return;
      final calendarId = await _ensureCalendar(settings);

      var from = wanted.first.start;
      var to = wanted.first.end;
      for (final e in wanted) {
        if (e.start.isBefore(from)) from = e.start;
        if (e.end.isAfter(to)) to = e.end;
      }
      from = DateTime(from.year, from.month, from.day);
      to = DateTime(to.year, to.month, to.day).add(const Duration(days: 1));

      final existing =
          await _cal.listEvents(from, to, calendarIds: [calendarId]);
      final wantedKeys = {for (final e in wanted) e.key};
      final haveKeys = <String>{};
      for (final ev in existing) {
        final key = CalendarLesson(
          title: ev.title,
          start: ev.startDate,
          end: ev.endDate,
          location: ev.location ?? "",
          description: ev.description ?? "",
        ).key;
        if (wantedKeys.contains(key) && haveKeys.add(key)) continue;
        await _cal.deleteEvent(instanceId: ev.instanceId);
      }
      for (final e in wanted) {
        if (haveKeys.contains(e.key)) continue;
        await _cal.createEvent(
          calendarId: calendarId,
          title: e.title,
          startDate: e.start,
          endDate: e.end,
          location: e.location.isEmpty ? null : e.location,
          description: e.description.isEmpty ? null : e.description,
        );
      }
    } catch (e) {
      debugPrint("CalendarSync: sync failed: $e");
    } finally {
      _running = false;
    }
  }

  /// The saved calendar if it still exists; else an existing writable
  /// "Tinta órarend" (left over after a reinstall or data wipe, since the
  /// app can't delete it when it's uninstalled); else a new one.
  static Future<String> _ensureCalendar(SettingsProvider settings) async {
    final calendars = await _cal.listCalendars();
    final found = pickCalendarId(
      [for (final c in calendars) (id: c.id, name: c.name, readOnly: c.readOnly)],
      saved: settings.calendarSyncId,
      name: calendarName,
    );
    if (found != null) {
      if (found != settings.calendarSyncId) {
        await settings.update(calendarSyncId: found);
      }
      return found;
    }
    final id =
        await _cal.createCalendar(name: calendarName, colorHex: "#3F7D5C");
    await settings.update(calendarSyncId: id);
    return id;
  }
}
