import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/models/subject.dart';

/// The user's own look for subjects: icon (subject id -> icon key), colour
/// (subject id -> ARGB as text) and room names (KRÉTA room -> own name).
/// Saved per account in user_data, never sent anywhere.
class SubjectExtras {
  final Map<String, String> icons;
  final Map<String, String> colors;
  final Map<String, String> rooms;

  const SubjectExtras({
    this.icons = const {},
    this.colors = const {},
    this.rooms = const {},
  });

  static const empty = SubjectExtras();

  void applyToSubject(GradeSubject subject) {
    subject.customIcon = icons[subject.id];
    subject.customColor = int.tryParse(colors[subject.id] ?? "");
  }

  /// Shows the own room name in [Lesson.room]; the KRÉTA name stays in
  /// [Lesson.originalRoom], so a rename can be changed or removed later.
  void applyToLesson(Lesson lesson) {
    applyToSubject(lesson.subject);
    final original = lesson.originalRoom ?? lesson.room;
    lesson.originalRoom = original;
    lesson.room = rooms[original.trim()] ?? original;
  }
}
