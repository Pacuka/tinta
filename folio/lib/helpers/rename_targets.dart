import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio_kreta_api/models/teacher.dart';

/// One row of the "Tárgyak és tanárok átnevezése" list.
class RenameTarget {
  final GradeSubject subject;
  final Teacher teacher;

  const RenameTarget(this.subject, this.teacher);
}

/// Collects every subject + teacher pair the user can rename, not only the
/// ones that already have a grade: pass grades first, then timetable lessons,
/// exams, homework and absences. A subject is listed once per teacher, so a
/// subject with two teachers gets two rows. Rows with an empty subject are
/// skipped; if a subject only appears without a teacher, it is still listed.
List<RenameTarget> collectRenameTargets(
  Iterable<(GradeSubject, Teacher)> pairs,
) {
  final targets = <RenameTarget>[];
  final seenPairs = <String>{};
  final withTeacher = <String>{};
  final noTeacher = <String, RenameTarget>{};

  for (final (subject, teacher) in pairs) {
    if (subject.id.isEmpty || subject.name.trim().isEmpty) continue;
    if (teacher.name.trim().isEmpty) {
      noTeacher.putIfAbsent(subject.id, () => RenameTarget(subject, teacher));
      continue;
    }
    if (!seenPairs.add("${subject.id}\u0000${teacher.id}")) continue;
    withTeacher.add(subject.id);
    targets.add(RenameTarget(subject, teacher));
  }

  for (final t in noTeacher.values) {
    if (!withTeacher.contains(t.subject.id)) targets.add(t);
  }

  targets.sort((a, b) {
    final bySubject = a.subject.name.toLowerCase().compareTo(
      b.subject.name.toLowerCase(),
    );
    if (bySubject != 0) return bySubject;
    return a.teacher.name.toLowerCase().compareTo(b.teacher.name.toLowerCase());
  });
  return targets;
}
