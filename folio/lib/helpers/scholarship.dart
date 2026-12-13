/// Szakképzési ösztöndíj estimate, 12/2020. (II. 7.) Korm. rendelet
/// 170–171. § (https://njt.jog.gov.hu/jogszabaly/2020-12-20-22).
///
/// The money depends on the PREVIOUS school year's year-end average, so the
/// current average can only tell what the student would get next year.
library;

/// "Az ösztöndíj alapja": one month of the szakirányú oktatás cost, set in
/// the yearly budget law. 100 000 Ft in 2025/26 and 2026/27.
/// UPDATE every September from the new budget law.
const int scholarshipBase = 100000;
const String scholarshipBaseYear = "2026/27";
const String scholarshipSource =
    "https://njt.jog.gov.hu/jogszabaly/2020-12-20-22";

/// Percent of the base for a year-end average, 171. § (1) b): 2,00–2,99: 8,
/// 3,00–3,99: 25, 4,00–4,49: 42, above 4,49: 59. Under 2,00: 0 (no band).
int scholarshipPercent(double average) {
  // The bands use two decimals; round so 3.996 is not read as "3,99".
  final a = (average * 100).round() / 100;
  if (a > 4.49) return 59;
  if (a >= 4.00) return 42;
  if (a >= 3.00) return 25;
  if (a >= 2.00) return 8;
  return 0;
}

int scholarshipAmount(double average) =>
    scholarshipBase * scholarshipPercent(average) ~/ 100;

/// The next band above [average]: (average needed, monthly amount), or null
/// if already in the top band.
(double, int)? nextScholarshipBand(double average) {
  const steps = [2.00, 3.00, 4.00, 4.50];
  for (final s in steps) {
    if (scholarshipPercent(average) < scholarshipPercent(s)) {
      return (s, scholarshipAmount(s));
    }
  }
  return null;
}

/// Only technikum / szakképző iskola students get it (not gimnázium, and
/// not the art szakgimnázium).
bool isVocationalSchool(String schoolName) {
  final n = schoolName.toLowerCase();
  return n.contains("technikum") ||
      n.contains("szakképző") ||
      n.contains("szakképzési centrum");
}

/// Unexcused lessons as the rule counts them: late arrivals add up, every
/// 45 late minutes = one lesson (a single 3-minute lateness is not a lesson).
int unexcusedLessons({required int missedLessons, required int lateMinutes}) =>
    missedLessons + lateMinutes ~/ 45;

/// What the card can say about NEXT school year.
enum ScholarshipOutlook {
  /// Not a vocational school, or the last year: nothing to show.
  none,

  /// Technikum 9.: next year (10.) is still the flat 8 000 Ft.
  flat,

  /// Next year's amount depends on this year's year-end average.
  estimate,
}

/// The year from a class name like "11.B", "9/A" or "10 C"; null if unknown.
/// Post-érettségi classes are written "1/13.A", "2/14.B": the year is the
/// number after the slash.
int? classYear(String? className) {
  final c = className ?? "";
  final post = RegExp(r'^\s*\d\s*/\s*(\d{1,2})').firstMatch(c);
  if (post != null) return int.tryParse(post.group(1)!);
  final m = RegExp(r'^\s*(\d{1,2})').firstMatch(c);
  return m == null ? null : int.tryParse(m.group(1)!);
}

bool _postSecondary(String? className) =>
    RegExp(r'^\s*\d\s*/\s*\d{1,2}').hasMatch(className ?? "");

/// Technikum: 9–10. ágazati alapoktatás (flat), 11–13. szakirányú.
/// Szakképző iskola: 9. flat, 10–11. szakirányú. Unknown class = estimate.
ScholarshipOutlook scholarshipOutlook(
    {required String schoolName, String? className}) {
  if (!isVocationalSchool(schoolName)) return ScholarshipOutlook.none;
  final year = classYear(className);
  if (year == null) return ScholarshipOutlook.estimate;
  // "X Általános Iskola és Technikum": grades 1–8 are not vocational.
  if (year < 9) return ScholarshipOutlook.none;
  final technikum = schoolName.toLowerCase().contains("technikum");
  // A two-year post-érettségi technikum class ends in 2/14.
  final lastYear = technikum ? (_postSecondary(className) ? 14 : 13) : 11;
  if (year >= lastYear) return ScholarshipOutlook.none;
  if (technikum && year <= 9) return ScholarshipOutlook.flat;
  return ScholarshipOutlook.estimate;
}
