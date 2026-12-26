import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:folio/helpers/rounding_limits.dart';
import 'package:folio/models/settings.dart';
import 'package:provider/provider.dart';
import 'package:i18n_extension/i18n_extension.dart' show I18n;
import 'grades_page.i18n.dart';
import 'package:folio/helpers/average_helper.dart';
import 'package:folio/ui/widgets/grade/grade_tile.dart';
import 'package:folio_kreta_api/models/grade.dart';

class GradeGraph extends StatelessWidget {
  const GradeGraph(
    this.grades, {
    super.key,
    this.classAvg = 0.0,
    this.classByMonth = const {},
    this.roundingLimits,
  });

  final List<Grade> grades;
  final double classAvg;

  /// A tárgy saját kerekítési határa a színekhez; null: a globális.
  final RoundingLimits? roundingLimits;

  /// DKT running class average by month (1..12). When there is one, the
  /// dashed class line follows it under each grade instead of staying flat.
  final Map<int, double> classByMonth;

  /// Class average for a grade's date: that month, or the last earlier month
  /// of the school year (Sept → Aug) DKT has a value for.
  static double? classAvgAt(Map<int, double> byMonth, DateTime date) {
    if (byMonth.isEmpty) return null;
    // school-year order: 9,10,11,12,1,...,8
    int order(int m) => (m + 3) % 12;
    final target = order(date.month);
    double? best;
    int bestOrder = -1;
    byMonth.forEach((m, v) {
      final o = order(m);
      if (o <= target && o > bestOrder) {
        bestOrder = o;
        best = v;
      }
    });
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final showClassAvg =
        Provider.of<SettingsProvider>(context).graphClassAvg;
    final points = grades
        .where((g) =>
            (g.type == GradeType.midYear || g.type == GradeType.ghost) &&
            // Only grades that count in the 1-5 average: a 0% weighted or a
            // percentage grade as the first point made the line start at 0.
            g.value.value >= 1 &&
            g.value.value <= 5 &&
            g.value.weight > 0 &&
            !g.value.percentage)
        .toList()
      ..sort((a, b) => a.date.compareTo(b.date));

    if (points.length < 2) return const SizedBox();

    // Running average: each spot = avg of all grades up to that index
    final spots = <FlSpot>[];
    for (int i = 0; i < points.length; i++) {
      final avg = AverageHelper.averageEvals(points.sublist(0, i + 1));
      spots.add(FlSpot(i.toDouble(), avg));
    }

    // DKT monthly class line, one spot under each grade.
    final classSpots = <FlSpot>[];
    if (showClassAvg && classByMonth.isNotEmpty) {
      for (int i = 0; i < points.length; i++) {
        final v = classAvgAt(classByMonth, points[i].date);
        if (v != null) classSpots.add(FlSpot(i.toDouble(), v.clamp(1.0, 5.0)));
      }
    }
    final monthlyClass = classSpots.length >= 2;
    // The label shows the newest class value (monthly) or the flat one.
    final labelAvg = monthlyClass ? classSpots.last.y : classAvg;
    final classLineColor =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.45);

    // Grade-color gradient anchored to the ACTUAL data range (not chart height).
    // fl_chart applies the gradient relative to the line's bounding box in
    // canvas space, so we compute stops based on real min/max spot values so
    // that the color always reflects the absolute 1-5 scale.
    final minDataY = spots.map((s) => s.y).reduce(min).clamp(1.0, 5.0);
    final maxDataY = spots.map((s) => s.y).reduce(max).clamp(1.0, 5.0);
    final dataRange = max(0.01, maxDataY - minDataY);

    final List<Color> lineColors = [];
    final List<double> lineStops = [];
    lineColors.add(gradeColor(
        context: context, value: minDataY, limits: roundingLimits));
    lineStops.add(0.0);
    // insert a color-stop at every integer grade boundary within the range
    for (int g = minDataY.floor() + 1; g <= maxDataY.ceil(); g++) {
      final v = g.clamp(1, 5).toDouble();
      if (v > minDataY && v < maxDataY) {
        lineColors.add(gradeColor(
        context: context, value: v, limits: roundingLimits));
        lineStops.add(((v - minDataY) / dataRange).clamp(0.001, 0.999));
      }
    }
    lineColors.add(gradeColor(
        context: context, value: maxDataY, limits: roundingLimits));
    lineStops.add(1.0);
    // LinearGradient requires ≥ 2 colors
    if (lineColors.length == 1) {
      lineColors.add(lineColors.first);
      lineStops.add(1.0);
    }

    final lineGradient = LinearGradient(
      begin: Alignment.bottomCenter,
      end: Alignment.topCenter,
      colors: lineColors,
      stops: lineStops,
    );

    // Area gradient: simple fade from the mid-value colour to transparent
    final midColor =
        gradeColor(
        context: context, value: (minDataY + maxDataY) / 2,
            limits: roundingLimits);
    final areaGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        midColor.withValues(alpha: 0.18),
        midColor.withValues(alpha: 0.0),
      ],
    );

    final labelColor =
        Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.4);

    return SizedBox(
      height: 150.0,
      child: LineChart(
        LineChartData(
          minY: 1.0,
          maxY: 5.0,
          minX: 0,
          maxX: (points.length - 1).toDouble().clamp(1.0, double.infinity),
          clipData: const FlClipData.all(),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 1,
            getDrawingHorizontalLine: (_) => FlLine(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.07),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                interval: 1,
                reservedSize: 28,
                getTitlesWidget: (value, _) {
                  if (value < 1 ||
                      value > 5 ||
                      value != value.roundToDouble()) {
                    return const SizedBox();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Text(
                      value.toInt().toString(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: labelColor,
                      ),
                    ),
                  );
                },
              ),
            ),
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              if (labelAvg >= 1.0 && showClassAvg)
                HorizontalLine(
                  y: labelAvg.clamp(1.0, 5.0),
                  // Monthly: the dashed bar below draws the line, this one
                  // only carries the label.
                  color: monthlyClass ? Colors.transparent : classLineColor,
                  strokeWidth: monthlyClass ? 0.0 : 1.5,
                  dashArray: [5, 5],
                  // Without a label nobody knows what the dashed line is.
                  label: HorizontalLineLabel(
                    show: true,
                    alignment: Alignment.bottomRight,
                    padding: const EdgeInsets.only(right: 4, top: 4),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
                    labelResolver: (_) {
                      final v = labelAvg.toStringAsFixed(2);
                      final shown = I18n.of(context).locale.languageCode == "en"
                          ? v
                          : v.replaceAll(".", ",");
                      return "${"dkt_class_avg".i18n} $shown";
                    },
                  ),
                ),
            ],
          ),
          lineBarsData: [
            if (monthlyClass)
              LineChartBarData(
                spots: classSpots,
                isCurved: false,
                color: classLineColor,
                barWidth: 1.5,
                dashArray: [5, 5],
                dotData: FlDotData(show: false),
              ),
            LineChartBarData(
              spots: spots,
              isCurved: true,
              curveSmoothness: 0.55,
              gradient: lineGradient,
              barWidth: 3.5,
              isStrokeCapRound: true,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: areaGradient,
              ),
            ),
          ],
          lineTouchData: LineTouchData(
            enabled: true,
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) =>
                  Theme.of(context).colorScheme.surfaceContainerHighest,
              getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
                if (monthlyClass && spot.barIndex == 0) {
                  final v = spot.y.toStringAsFixed(2);
                  final shown = I18n.of(context).locale.languageCode == "en"
                      ? v
                      : v.replaceAll(".", ",");
                  return LineTooltipItem(
                    "${"dkt_class_avg".i18n} $shown",
                    TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withValues(alpha: 0.7),
                    ),
                  );
                }
                return LineTooltipItem(
                  spot.y.toStringAsFixed(2),
                  TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: gradeColor(
        context: context, value: spot.y, limits: roundingLimits),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }
}
