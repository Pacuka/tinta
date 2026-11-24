import 'package:flutter/material.dart';
import 'package:folio/helpers/average_helper.dart';
import 'package:folio_kreta_api/models/grade.dart';

/// "4,33" – Hungarian decimal comma; 0 (no grades) shows a dash.
String formatAverage(double v) =>
    v == 0 ? '–' : v.toStringAsFixed(2).replaceAll('.', ',');

/// Color for an average: blends the two neighbouring grade colors, so 4,50
/// sits between the 4 and the 5 color. [gradeColors] index 0..4 = grade 1..5.
Color averageColor(double avg, List<Color> gradeColors) {
  final v = avg.clamp(1.0, 5.0);
  final lo = v.floor();
  final frac = v - lo;
  if (frac == 0) return gradeColors[lo - 1];
  return Color.lerp(gradeColors[lo - 1], gradeColors[lo], frac)!;
}

/// Running average after each grade (oldest first), sampled down to
/// [maxPoints] (the last point is always the current average).
List<double> averageTrend(List<Grade> grades, {int maxPoints = 12}) {
  if (grades.length < 2) return [];
  final sorted = [...grades]..sort((a, b) => a.date.compareTo(b.date));
  final running = <double>[];
  for (var i = 1; i <= sorted.length; i++) {
    running.add(AverageHelper.averageEvals(sorted.sublist(0, i)));
  }
  if (running.length <= maxPoints) return running;
  final n = running.length;
  return List.generate(
      maxPoints, (i) => running[(i * (n - 1) / (maxPoints - 1)).round()]);
}

/// How one grade moved its subject average.
class GradeImpact {
  const GradeImpact({required this.before, required this.after});
  final double before;
  final double after;
  double get delta => after - before;
}

/// Effect of each counted grade on its subject average, keyed by [Grade.id].
/// Counted = mid-year, weight > 0, value 1..5 (same set the average uses).
/// The first counted grade has no "before", so it is left out.
Map<String, GradeImpact> gradeImpacts(List<Grade> subjectGrades) {
  final counted = subjectGrades
      .where((g) =>
          g.type == GradeType.midYear &&
          g.value.weight > 0 &&
          g.value.value >= 1 &&
          g.value.value <= 5)
      .toList()
    ..sort((a, b) {
      final d = a.date.compareTo(b.date);
      if (d != 0) return d;
      final w = a.writeDate.compareTo(b.writeDate);
      return w != 0 ? w : a.id.compareTo(b.id);
    });
  final out = <String, GradeImpact>{};
  double sum = 0, weights = 0;
  for (final g in counted) {
    final w = g.value.weight / 100;
    final before = weights == 0 ? null : sum / weights;
    sum += g.value.value * w;
    weights += w;
    if (before != null) {
      out[g.id] = GradeImpact(before: before, after: sum / weights);
    }
  }
  return out;
}

/// "+0,21", "−0,15" (real minus sign), "±0,00" when it barely moved.
String formatImpact(double delta) {
  if (delta.abs() < 0.005) return '±0,00';
  final s = delta.abs().toStringAsFixed(2).replaceAll('.', ',');
  return delta > 0 ? '+$s' : '−$s';
}

/// Impact of [grade] among the [allGrades] of its subject (null if none).
GradeImpact? impactOf(Grade grade, List<Grade> allGrades) {
  if (grade.type != GradeType.midYear) return null;
  return gradeImpacts(
      allGrades.where((g) => g.subject == grade.subject).toList())[grade.id];
}
