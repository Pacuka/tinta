import 'dart:math' as math;

import 'package:folio/utils/format.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:intl/intl.dart';

/// The day on a timetable tab: H, K, Sze, Cs, P in Hungarian (one letter
/// would cut "Sz" and "Cs" in half), the first letter elsewhere.
String dayTabLabel(DateTime date, String locale) {
  if (locale.startsWith('hu')) return DateFormat('EEE', locale).format(date);
  return DateFormat('EEEE', locale).format(date).capital().substring(0, 1);
}

/// How many lesson rows the full screen timetable needs: up to the highest
/// lesson number, since a day may start late.
int lessonRowCount(List<List<Lesson>> days) => days
    .expand((d) => d)
    .where((l) => l.subject.id != '' || l.isEmpty)
    .map((l) => int.tryParse(l.lessonIndex) ?? 0)
    .fold(0, math.max);
