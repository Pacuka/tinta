import 'package:folio/ui/date_widget.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_mobile_ui/common/widgets/grade/grade_viewable.dart'
    as mobile;
import 'package:folio_mobile_ui/common/widgets/grade/new_grades.dart' as mobile;

/// Hidden behind the surprise card until opened.
bool isNewGrade(Grade grade, DateTime? lastSeenDate) =>
    lastSeenDate != null &&
    grade.type == GradeType.midYear &&
    grade.value.value != 0 &&
    grade.value.weight != 0 &&
    grade.arrived.isAfter(lastSeenDate);

List<Grade> newGrades(List<Grade> providerGrades, DateTime? lastSeenDate) =>
    providerGrades.where((g) => isNewGrade(g, lastSeenDate)).toList()
      ..sort((a, b) => a.arrived.compareTo(b.arrived));

List<DateWidget> getWidgets(
    List<Grade> providerGrades, DateTime? lastSeenDate) {
  List<DateWidget> items = [];
  for (var grade in providerGrades) {
    if (grade.type == GradeType.midYear && !isNewGrade(grade, lastSeenDate)) {
      items.add(DateWidget(
        key: grade.id,
        date: grade.date,
        widget: mobile.GradeViewable(grade),
      ));
    }
  }
  return items;
}

List<DateWidget> getNewWidgets(
    List<Grade> providerGrades, DateTime? lastSeenDate) {
  final fresh = newGrades(providerGrades, lastSeenDate);
  if (fresh.isEmpty) return [];
  return [
    DateWidget(
      key: "new_grades",
      date: fresh.last.arrived,
      widget: mobile.NewGradesSurprise(fresh),
    )
  ];
}
