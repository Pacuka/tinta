import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/hidden_lessons.dart';
import 'package:folio/models/subject_extras.dart';
import 'package:folio_kreta_api/models/lesson.dart';

// 2026-12-16 = szerda
Lesson lesson({String subject = "ANG", String index = "8", String day = "2026-12-16",
        String start = "14:30", String exam = ""}) =>
    Lesson.fromJson({
      "Uid": "1",
      "Tantargy": {"Uid": subject, "Nev": subject == "ANG" ? "angol nyelv" : "matematika"},
      "Nev": subject == "ANG" ? "angol nyelv" : "matematika",
      "Oraszam": int.tryParse(index),
      "Datum": "${day}T00:00:00Z",
      "KezdetIdopont": "${day}T$start:00Z",
      "VegIdopont": "${day}T$start:00Z",
      if (exam.isNotEmpty) "BejelentettSzamonkeresUid": exam,
      "TeremNeve": "104",
      "TanarNeve": "Kovács Anna",
    });

void main() {
  test('same subject, weekday and lesson number match on every week', () {
    final a = lesson();
    final nextWeek = lesson(day: "2026-12-23");
    expect(SubjectExtras.hiddenKey(a), SubjectExtras.hiddenKey(nextWeek));
    expect(SubjectExtras.hiddenKey(a),
        isNot(SubjectExtras.hiddenKey(lesson(index: "7"))));
    expect(SubjectExtras.hiddenKey(a),
        isNot(SubjectExtras.hiddenKey(lesson(day: "2026-12-17"))));
    expect(SubjectExtras.hiddenKey(a),
        isNot(SubjectExtras.hiddenKey(lesson(subject: "MAT"))));
  });

  test('applyToLesson marks hidden lessons, an exam keeps it visible', () {
    final extras = SubjectExtras(
        hiddenLessons: {SubjectExtras.hiddenKey(lesson()): "x"});
    final l = lesson(day: "2026-12-23");
    extras.applyToLesson(l);
    expect(l.hidden, isTrue);
    final withExam = lesson(day: "2026-12-23", exam: "E1");
    extras.applyToLesson(withExam);
    expect(withExam.hidden, isFalse);
    final other = lesson(index: "1");
    extras.applyToLesson(other);
    expect(other.hidden, isFalse);
    SubjectExtras.empty.applyToLesson(l);
    expect(l.hidden, isFalse);
  });

  test('label', () {
    final l = lesson();
    expect(hiddenLessonLabel(l, "hu"), endsWith("· szerda 8. óra"));
    expect(hiddenLessonLabel(l, "de"), endsWith("· Mittwoch 8. Stunde"));
    expect(hiddenLessonLabel(l, "xx"), endsWith("· szerda 8. óra"));
  });
}
