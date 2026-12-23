import 'package:folio/theme/glass.dart';
import 'package:flutter/material.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/ui/widgets/grade/grade_tile.dart';
import 'package:folio/utils/format.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:provider/provider.dart';

import 'record_page_scaffold.dart';
import 'records.i18n.dart';

/// Half-year, year-end (and quarter) grades in one place, newest period
/// first. Shown in Több only once the school has given such grades.
class CertificatesPage extends StatelessWidget {
  const CertificatesPage({super.key});

  static const _order = [
    GradeType.endYear,
    GradeType.halfYear,
    GradeType.fourthQ,
    GradeType.thirdQ,
    GradeType.secondQ,
    GradeType.firstQ,
    GradeType.levelExam,
  ];

  static bool shown(BuildContext context) => Provider.of<GradeProvider>(context)
      .grades
      .any((g) => _order.contains(g.type));

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<GradeProvider>(context);
    final settings = Provider.of<SettingsProvider>(context);
    final scheme = Theme.of(context).colorScheme;

    String subjectName(Grade g) =>
        (g.subject.isRenamed && settings.renamedSubjectsEnabled
            ? g.subject.renamedTo
            : null) ??
        g.subject.name.capital();

    final children = <Widget>[];
    for (final type in _order) {
      final list = provider.grades.where((g) => g.type == type).toList()
        ..sort((a, b) => subjectName(a).compareTo(subjectName(b)));
      if (list.isEmpty) continue;
      children.add(recordSectionHeader(context, type.name.i18n));
      children.add(Container(
        decoration: BoxDecoration(
          border: Border.fromBorderSide(glassHairline(context)),
          color: scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(20.0),
        ),
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: Column(children: [
          for (final g in list)
            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
              child: Row(children: [
                Expanded(
                  child: Text(subjectName(g),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15.5, fontWeight: FontWeight.w600)),
                ),
                const SizedBox(width: 12.0),
                GradeValueWidget(g.value,
                    size: 32.0, complemented: g.description == 'Dicséret'),
              ]),
            ),
        ]),
      ));
    }

    return RecordPageScaffold(
      title: "certificates".i18n,
      onRefresh: provider.fetch,
      children: children,
    );
  }
}
