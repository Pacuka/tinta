import 'package:folio/helpers/rounding_limits.dart';
import 'package:folio_kreta_api/models/subject.dart';

/// Tárgyak, amelyekből a kerekített év végi jegy most egyes lenne.
///
/// Nem fix 2,00 a határ: a tárgy saját kerekítése (vagy a beállításokban
/// megadott) dönt, pl. 1,60 kettes, ha a kerekítés 0,5-nél fordul.
List<GradeSubject> failingSubjects(
    Map<GradeSubject, double> subjectAvgs, RoundingLimits general) {
  return subjectAvgs.entries
      .where((e) {
        if (e.value <= 0) return false;
        return (e.key.customRounding ?? general).mark(e.value) <= 1;
      })
      .map((e) => e.key)
      .toList()
    ..sort((a, b) => a.name.compareTo(b.name));
}
