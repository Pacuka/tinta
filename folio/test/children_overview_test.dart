import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/children_overview.dart';
import 'package:folio_kreta_api/models/absence.dart';
import 'package:folio_kreta_api/models/exam.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/models/note.dart';

final now = DateTime(2026, 12, 14, 10, 0);

Grade grade(int value, DateTime date) => Grade.fromJson({
      "Uid": "$value-${date.toIso8601String()}",
      "KeszitesDatuma": date.toIso8601String(),
      "SzamErtek": value,
      "SulySzazalekErteke": 100,
      "Tipus": {"Uid": "1", "Nev": "evkozi_jegy_ertekeles"},
      "Tantargy": {"Uid": "S1", "Nev": "matematika"},
    });

Lesson lesson(int index, int hour, {String status = "Naplozott"}) =>
    Lesson.fromJson({
      "Uid": "L$index",
      "Datum": DateTime(2026, 12, 14).toIso8601String(),
      "KezdetIdopont": DateTime(2026, 12, 14, hour).toIso8601String(),
      "VegIdopont": DateTime(2026, 12, 14, hour, 45).toIso8601String(),
      "Oraszam": index,
      "Allapot": {"Uid": "1", "Nev": status, "Leiras": status},
      "Tantargy": {"Uid": "S$index", "Nev": "Tárgy $index"},
    });

Exam exam(String id, DateTime write) => Exam.fromJson({
      "Uid": id,
      "BejelentesDatuma": DateTime(2026, 12, 1).toIso8601String(),
      "Datum": write.toIso8601String(),
      "Tantargy": {"Uid": "S1", "Nev": "fizika"},
    });

void main() {
  test('today: lessons in order, cancelled ones left out, day end', () {
    final s = ChildSummary.of(
      now: now,
      lessons: [lesson(2, 9), lesson(1, 8), lesson(3, 10, status: "Elmaradt")],
      grades: [],
      exams: [],
      homework: [],
      absences: [],
      messages: [],
    );
    expect(s.today.map((l) => l.lessonIndex), ["1", "2"]);
    expect(s.dayEnd, DateTime(2026, 12, 14, 9, 45));
  });

  test('grades: newest three, new = last 7 days', () {
    final s = ChildSummary.of(
      now: now,
      lessons: [],
      grades: [
        grade(5, DateTime(2026, 12, 13)),
        grade(3, DateTime(2026, 11, 2)),
        grade(4, DateTime(2026, 12, 10)),
        grade(2, DateTime(2026, 12, 1)),
      ],
      exams: [],
      homework: [],
      absences: [],
      messages: [],
    );
    expect(s.recentGrades.map((g) => g.value.value), [5, 4, 2]);
    expect(s.newGrades, 2);
    expect(s.dayEnd, isNull);
  });

  test('exams: by the day they are written, from today on', () {
    final s = ChildSummary.of(
      now: now,
      lessons: [],
      grades: [],
      exams: [
        exam("later", DateTime(2026, 12, 18)),
        exam("past", DateTime(2026, 12, 11)),
        exam("today", DateTime(2026, 12, 14)),
      ],
      homework: [],
      absences: [],
      messages: [],
    );
    expect(s.exams.map((e) => e.id), ["today", "later"]);
  });

  test('absences counted by state', () {
    Absence a(String id, String state) => Absence.fromJson({
          "Uid": id,
          "IgazolasAllapota": state,
          "Datum": DateTime(2026, 12, 1).toIso8601String(),
        });
    final s = ChildSummary.of(
      now: now,
      lessons: [],
      grades: [],
      exams: [],
      homework: [],
      absences: [a("1", "Igazolatlan"), a("2", "Igazolt"), a("3", "Igazolando")],
      messages: [],
    );
    expect(s.unexcused, 1);
    expect(s.pending, 1);
  });

  test('notes: all of the year and the last 7 days', () {
    Note note(String id, DateTime d) => Note.fromJson({
          "Uid": id,
          "Cim": "Dicséret",
          "Tartalom": "Szép munka.",
          "TartalomFormazott": "Szép munka.",
          "Datum": d.toIso8601String(),
          "KeszitoTanarNeve": "Kamu Tanár",
        });
    final s = ChildSummary.of(
      now: now,
      lessons: [],
      grades: [],
      exams: [],
      homework: [],
      absences: [],
      messages: [],
      notes: [
        note("1", DateTime(2026, 12, 12)),
        note("2", DateTime(2026, 10, 1)),
      ],
    );
    expect(s.notes, 2);
    expect(s.newNotes, 1);
    expect(s.absences, 0);
  });
}
