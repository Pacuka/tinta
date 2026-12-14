import 'package:folio_kreta_api/models/lesson.dart';

const _days = {
  "hu": ["hétfő", "kedd", "szerda", "csütörtök", "péntek", "szombat", "vasárnap"],
  "en": ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday"],
  "de": ["Montag", "Dienstag", "Mittwoch", "Donnerstag", "Freitag", "Samstag", "Sonntag"],
};

/// "Matematika · szerda 8. óra" — the name of a hidden lesson in the list.
String hiddenLessonLabel(Lesson lesson, String languageCode) {
  final lang = _days.containsKey(languageCode) ? languageCode : "hu";
  final day = _days[lang]![lesson.date.weekday - 1];
  final subject = lesson.subject.renamedTo ?? lesson.name;
  final n = int.tryParse(lesson.lessonIndex);
  final time =
      "${lesson.start.hour}:${lesson.start.minute.toString().padLeft(2, "0")}";
  final slot = switch (lang) {
    "en" => n != null ? "lesson $n" : time,
    "de" => n != null ? "$n. Stunde" : time,
    _ => n != null ? "$n. óra" : time,
  };
  return "$subject · $day $slot";
}
