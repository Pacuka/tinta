import 'dart:math';

import 'package:flutter/material.dart';
import 'package:folio/ui/widgets/grade/grade_tile.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_mobile_ui/common/panel/panel.dart';

import 'grades_page.i18n.dart';

/// Hány darab 1-es, 2-es … 5-ös van [grades]-ben (index 0 = egyes).
List<int> gradeCounts(List<Grade> grades) =>
    List.generate(5, (i) => grades.where((g) => g.value.value == i + 1).length);

/// Az ötöstől az egyesig sávok: jegy, arányos sáv, darabszám.
/// A Statisztika lapja és a tárgyoldal is ezt használja.
class GradeDistributionBars extends StatelessWidget {
  const GradeDistributionBars({super.key, required this.grades});

  final List<Grade> grades;

  @override
  Widget build(BuildContext context) {
    final counts = gradeCounts(grades);
    final maxCount = counts.reduce(max).toDouble();

    return Column(
      children: [
        for (int value = 5; value >= 1; value--)
          _BarRow(
            value: value,
            count: counts[value - 1],
            maxCount: maxCount,
          ),
      ],
    );
  }
}

class _BarRow extends StatelessWidget {
  const _BarRow(
      {required this.value, required this.count, required this.maxCount});

  final int value;
  final int count;
  final double maxCount;

  @override
  Widget build(BuildContext context) {
    final color = gradeColor(context: context, value: value.toDouble());
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                value.toString(),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: color,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: maxCount > 0 ? count / maxCount : 0,
                backgroundColor:
                    Theme.of(context).colorScheme.surfaceContainerHighest,
                valueColor:
                    AlwaysStoppedAnimation(color.withValues(alpha: 0.75)),
                minHeight: 10,
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 24,
            child: Text(
              count.toString(),
              textAlign: TextAlign.right,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Jegyeloszlás egy tárgy oldalán (Folióból visszahozva): összecsukott
/// kártya „N jegy” címmel, koppintásra nyílik.
class SubjectGradeDistribution extends StatefulWidget {
  const SubjectGradeDistribution({super.key, required this.grades});

  final List<Grade> grades;

  @override
  State<SubjectGradeDistribution> createState() =>
      _SubjectGradeDistributionState();
}

class _SubjectGradeDistributionState extends State<SubjectGradeDistribution> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final total = gradeCounts(widget.grades).fold(0, (a, b) => a + b);
    final onSurface = Theme.of(context).colorScheme.onSurface;

    return Panel(
      padding: EdgeInsets.zero,
      child: Semantics(
        button: true,
        expanded: _open,
        label: 'subject_dist_semantics'.i18n,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setState(() => _open = !_open),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
            child: AnimatedSize(
              duration: const Duration(milliseconds: 233),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.bar_chart_rounded,
                          size: 18, color: onSurface.withValues(alpha: 0.6)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'grades_cnt'.i18n.fill([total.toString()]),
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w700),
                        ),
                      ),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: const Duration(milliseconds: 233),
                        child: Icon(Icons.keyboard_arrow_down_rounded,
                            color: onSurface.withValues(alpha: 0.6)),
                      ),
                    ],
                  ),
                  if (_open) ...[
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.only(right: 4),
                      child: GradeDistributionBars(grades: widget.grades),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
