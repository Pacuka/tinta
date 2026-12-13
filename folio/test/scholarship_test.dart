import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/scholarship.dart';

void main() {
  test('bands follow 171. § (1) b)', () {
    expect(scholarshipPercent(1.99), 0);
    expect(scholarshipPercent(2.00), 8);
    expect(scholarshipPercent(2.99), 8);
    expect(scholarshipPercent(3.00), 25);
    expect(scholarshipPercent(3.99), 25);
    expect(scholarshipPercent(4.00), 42);
    expect(scholarshipPercent(4.49), 42);
    expect(scholarshipPercent(4.50), 59);
    expect(scholarshipPercent(5.00), 59);
  });

  test('amounts from the 100 000 Ft base', () {
    expect(scholarshipAmount(3.5), 25000);
    expect(scholarshipAmount(4.8), 59000);
  });

  test('next band hint', () {
    expect(nextScholarshipBand(3.7), (4.00, 42000));
    expect(nextScholarshipBand(4.2), (4.50, 59000));
    expect(nextScholarshipBand(4.9), isNull);
  });

  test('3.996 is not cut down to 3.99', () {
    expect(scholarshipPercent(3.996), 42);
  });

  test('only vocational schools', () {
    expect(isVocationalSchool("Kandó Kálmán Technikum"), isTrue);
    expect(isVocationalSchool("Valami Szakképző Iskola"), isTrue);
    expect(isVocationalSchool("Fazekas Mihály Gimnázium"), isFalse);
  });

  test('outlook by school and class', () {
    const t = "Kandó Kálmán Technikum";
    expect(classYear("11.B"), 11);
    expect(classYear("9/A"), 9);
    expect(classYear(null), isNull);
    expect(scholarshipOutlook(schoolName: t, className: "9.A"),
        ScholarshipOutlook.flat);
    expect(scholarshipOutlook(schoolName: t, className: "10.A"),
        ScholarshipOutlook.estimate);
    expect(scholarshipOutlook(schoolName: t, className: "13.A"),
        ScholarshipOutlook.none);
    expect(scholarshipOutlook(schoolName: t),
        ScholarshipOutlook.estimate);
    expect(scholarshipOutlook(schoolName: "X Gimnázium", className: "11.A"),
        ScholarshipOutlook.none);
    expect(
        scholarshipOutlook(
            schoolName: "Y Szakképző Iskola", className: "9.C"),
        ScholarshipOutlook.estimate);
  });

  test('post-érettségi classes and SZC names', () {
    const t = "Kandó Kálmán Technikum";
    expect(classYear("1/13.A"), 13);
    expect(classYear("2/14.B"), 14);
    expect(scholarshipOutlook(schoolName: t, className: "1/13.A"),
        ScholarshipOutlook.estimate);
    expect(scholarshipOutlook(schoolName: t, className: "2/14.B"),
        ScholarshipOutlook.none);
    expect(isVocationalSchool("Budapesti Gépészeti Szakképzési Centrum"),
        isTrue);
  });

  test('late minutes add up to lessons', () {
    expect(unexcusedLessons(missedLessons: 0, lateMinutes: 7 * 5), 0);
    expect(unexcusedLessons(missedLessons: 6, lateMinutes: 45), 7);
  });

  test('primary classes of a combined school get no card', () {
    const t = "Kitalált Általános Iskola és Technikum";
    expect(scholarshipOutlook(schoolName: t, className: "7.A"),
        ScholarshipOutlook.none);
    expect(scholarshipOutlook(schoolName: t, className: "1.B"),
        ScholarshipOutlook.none);
    expect(scholarshipOutlook(schoolName: t, className: "9.A"),
        ScholarshipOutlook.flat);
  });
}
