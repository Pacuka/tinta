import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/models/school_calendar.dart';
import 'package:intl/intl.dart';

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

bool _weekend(DateTime d) =>
    d.weekday == DateTime.saturday || d.weekday == DateTime.sunday;

/// "5-én", "1-jén", "2-án": the date suffix follows the ordinal
/// (elsején, másodikán, tizenkettedikén ...).
String dateSuffix(int day) {
  if (day == 1) return "$day-jén";
  if (day == 2) return "$day-án";
  if (day == 10) return "$day-én";
  if (day == 20 || day == 30) return "$day-án";
  const an = {3, 6, 8};
  return an.contains(day % 10) ? "$day-án" : "$day-én";
}

const _named = {"oszi_szunet", "teli_szunet", "tavaszi_szunet"};

/// The break starting right after [today] (only a weekend in between).
/// Long ones only: a single day off is not a break worth wishing for.
SchoolCalendarItem? breakAfter(List<SchoolCalendarItem> items, DateTime today) {
  final t = _day(today);
  for (final it in items) {
    if (!it.isFree || !it.type.contains("szunet")) continue;
    if (!it.first.isAfter(t)) continue;
    var gapOk = true;
    for (var d = t.add(const Duration(days: 1));
        d.isBefore(it.first);
        d = d.add(const Duration(days: 1))) {
      if (!_weekend(d)) gapOk = false;
    }
    if (!gapOk) continue;
    if (_named.contains(it.type) || it.length >= 5) return it;
  }
  return null;
}

String breakEmoji(String type) => switch (type) {
      "teli_szunet" => "🎄",
      "oszi_szunet" => "🍂",
      "tavaszi_szunet" => "🌷",
      _ => "🎉",
    };

class BreakGreeting {
  const BreakGreeting(this.key, this.title, this.body);

  /// The break's first day: the greeting goes out once per break.
  final String key;
  final String title;
  final String body;
}

/// "Kellemes téli szünetet, Botond! 🎄" once the last lesson of the last
/// school day before a break is over; null at any other time.
BreakGreeting? breakGreeting({
  required List<SchoolCalendarItem> items,
  required List<Lesson> lessons,
  required DateTime now,
  String? firstName,
}) {
  final today = _day(now);
  final todays = lessons.where((l) =>
      _day(l.date) == today &&
      l.subject.id != '' &&
      !l.isEmpty &&
      l.status?.name != "Elmaradt");
  if (todays.isEmpty) return null;
  final lastEnd =
      todays.map((l) => l.end).reduce((a, b) => a.isAfter(b) ? a : b);
  if (now.isBefore(lastEnd)) return null;

  final it = breakAfter(items, today);
  if (it == null) return null;

  final title = it.title.trim();
  final what = title.toLowerCase().endsWith("szünet")
      ? "${title.toLowerCase()}et"
      : "szünetet";
  final emoji = breakEmoji(it.type);
  final name = (firstName ?? "").trim();
  final head = "Kellemes $what${name.isEmpty ? "" : ", $name"}! $emoji";

  var back = it.last.add(const Duration(days: 1));
  while (_weekend(back)) {
    back = back.add(const Duration(days: 1));
  }
  final month = DateFormat("MMMM", "hu").format(back);
  final body =
      "${month[0].toUpperCase()}${month.substring(1)} ${dateSuffix(back.day)} folytatjuk.";

  return BreakGreeting(it.first.toIso8601String(), head, body);
}
