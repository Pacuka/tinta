import 'package:folio/helpers/average_helper.dart';
import 'package:folio_kreta_api/models/subject.dart';

/// Tárgyak, amelyekből a kerekített év végi jegy most egyes lenne.
///
/// Nem fix 2,00 a határ: a tárgy saját kerekítése (vagy a beállításokban
/// megadott) dönt, pl. 1,60 kettes, ha a kerekítés 0,5-nél fordul.
List<GradeSubject> failingSubjects(
    Map<GradeSubject, double> subjectAvgs, num defaultRounding) {
  return subjectAvgs.entries
      .where((e) {
        if (e.value <= 0) return false;
        final threshold = AverageHelper.roundingThreshold(
            e.key.customRounding, defaultRounding);
        return AverageHelper.roundAverage(e.value, threshold) <= 1;
      })
      .map((e) => e.key)
      .toList()
    ..sort((a, b) => a.name.compareTo(b.name));
}
