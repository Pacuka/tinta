import 'package:flutter_test/flutter_test.dart';
import 'package:folio/models/subject_extras.dart';
import 'package:folio_kreta_api/models/category.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/models/subject.dart';

GradeSubject sub() =>
    GradeSubject(id: 'MAT', name: 'matematika', category: Category(id: ''));

Lesson lesson(String room) => Lesson.fromJson({
      "Uid": "1",
      "Tantargy": {"Uid": "MAT", "Nev": "matematika"},
      "TeremNeve": room,
      "TanarNeve": "Kovács Anna",
    });

void main() {
  const extras = SubjectExtras(
    icons: {'MAT': 'function'},
    colors: {'MAT': '4293212469'},
    rooms: {'F.12-Inf2': 'Gépterem'},
  );

  test('icon and colour are put on the subject', () {
    final s = sub();
    extras.applyToSubject(s);
    expect(s.customIcon, 'function');
    expect(s.customColor, 4293212469);
    SubjectExtras.empty.applyToSubject(s);
    expect(s.customIcon, isNull);
    expect(s.customColor, isNull);
  });

  test('room shows own name, KRÉTA name is kept', () {
    final l = lesson('F.12-Inf2');
    extras.applyToLesson(l);
    expect(l.room, 'Gépterem');
    expect(l.originalRoom, 'F.12-Inf2');
  });

  test('removing the room name brings back the KRÉTA name', () {
    final l = lesson('F.12-Inf2');
    extras.applyToLesson(l);
    SubjectExtras.empty.applyToLesson(l);
    expect(l.room, 'F.12-Inf2');
  });

  test('rooms without a new name stay as they are', () {
    final l = lesson('104');
    extras.applyToLesson(l);
    expect(l.room, '104');
  });
}
