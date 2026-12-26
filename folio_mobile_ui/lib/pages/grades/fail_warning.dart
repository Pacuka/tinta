import 'package:flutter/material.dart';
import 'package:folio/helpers/fail_check.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:provider/provider.dart';

import 'grades_page.i18n.dart';

/// Bukásfigyelmeztetés a Tantárgyak fülön (Folióból visszahozva, Tinta
/// kártyaként). Semmit nem mutat, ha nincs bukásra álló tárgy.
class FailWarning extends StatelessWidget {
  const FailWarning({super.key, required this.subjectAvgs});

  final Map<GradeSubject, double> subjectAvgs;

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);
    final failing = failingSubjects(subjectAvgs, settings.roundingLimits);
    if (failing.isEmpty) return const SizedBox.shrink();

    final cs = Theme.of(context).colorScheme;
    final red = settings.gradeColors[0];
    final names = failing.map((s) => s.renamedTo ?? s.name).join(', ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
        decoration: BoxDecoration(
          color: Color.alphaBlend(red.withValues(alpha: 0.10), cs.surface),
          borderRadius: BorderRadius.circular(glassRadius(context, 16)),
          border: Border.fromBorderSide(glassHairline(context)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: red.withValues(alpha: 0.18),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.warning_amber_rounded, size: 20, color: red),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'fail_title'.i18n.fill([failing.length]),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    names,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface.withValues(alpha: 0.75),
                    ),
                  ),
                  Text(
                    'fail_hint'.i18n,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: cs.onSurface.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
