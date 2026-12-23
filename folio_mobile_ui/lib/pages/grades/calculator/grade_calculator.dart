import 'dart:math';

import 'package:folio_kreta_api/models/category.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/models/subject.dart';
import 'package:folio_kreta_api/models/teacher.dart';
import 'package:folio_mobile_ui/common/custom_snack_bar.dart';
import 'package:folio/ui/widgets/grade/grade_tile.dart';
import 'package:folio_mobile_ui/pages/grades/calculator/grade_calculator_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'grade_calculator.i18n.dart';
import 'package:folio_mobile_ui/common/tinta_switch.dart';

class GradeCalculator extends StatefulWidget {
  const GradeCalculator(this.subject, {super.key, this.aboveNavbar = true});

  final GradeSubject? subject;

  /// Leaves room for the floating bottom bar (there is none by the sidebar).
  final bool aboveNavbar;

  @override
  GradeCalculatorState createState() => GradeCalculatorState();
}

class GradeCalculatorState extends State<GradeCalculator> {
  late GradeCalculatorProvider calculatorProvider;

  int newValue = 5;
  int newWeight = 100;

  @override
  Widget build(BuildContext context) {
    calculatorProvider = Provider.of<GradeCalculatorProvider>(context);
    final bottom =
        MediaQuery.of(context).padding.bottom + (widget.aboveNavbar ? 82 : 0);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(20, 14, 20, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 32,
            height: 3,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .onSurface
                  .withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          if (calculatorProvider.ghosts.isNotEmpty) ...[
            _AddedGrades(
              ghosts: calculatorProvider.ghosts,
              onRemove: calculatorProvider.removeGrade,
              onRemoveAll: () {
                for (final g in List<Grade>.from(calculatorProvider.ghosts)) {
                  calculatorProvider.removeGrade(g);
                }
              },
            ),
            const SizedBox(height: 14),
          ],

          // Grade buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: List.generate(5, (i) {
              final grade = i + 1;
              final selected = newValue == grade;
              final gColor =
                  gradeColor(context: context, value: grade.toDouble());
              return GestureDetector(
                onTap: () => setState(() => newValue = grade),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  width: selected ? 50 : 42,
                  height: selected ? 50 : 42,
                  decoration: BoxDecoration(
                    color: selected
                        ? gColor
                        : Theme.of(context).colorScheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                    boxShadow: selected
                        ? [
                            BoxShadow(
                              color: gColor.withValues(alpha: 0.35),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            )
                          ]
                        : null,
                  ),
                  child: Center(
                    child: Text(
                      grade.toString(),
                      style: TextStyle(
                        fontSize: selected ? 22 : 17,
                        fontWeight: FontWeight.bold,
                        color: selected
                            ? Colors.white
                            : Theme.of(context)
                                .colorScheme
                                .onSurface
                                .withValues(alpha: 0.7),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),

          const SizedBox(height: 14),

          // Weight slider
          Row(
            children: [
              Text(
                '%',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurface
                      .withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: TintaSlider(
                  value: newWeight.toDouble(),
                  min: 0,
                  max: 400,
                  divisions: 16,
                  label: '$newWeight%',
                  activeColor: Theme.of(context).colorScheme.secondary,
                  onChanged: (v) => setState(() => newWeight = v.round()),
                ),
              ),
              SizedBox(
                width: 46,
                child: Text(
                  '$newWeight%',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Add button
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.secondary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                elevation: 0,
              ),
              onPressed: () {
                if (calculatorProvider.ghosts.length >= 50) {
                  ScaffoldMessenger.of(context).showSnackBar(CustomSnackBar(
                      content: Text("limit_reached".i18n), context: context));
                  return;
                }

                DateTime date;
                if (calculatorProvider.ghosts.isNotEmpty) {
                  final g = List<Grade>.from(calculatorProvider.ghosts)
                    ..sort((a, b) => -a.writeDate.compareTo(b.writeDate));
                  date = g.first.date.add(const Duration(days: 7));
                } else {
                  final g = calculatorProvider.grades
                      .where((e) =>
                          e.type == GradeType.midYear &&
                          (e.subject == widget.subject ||
                              widget.subject == null))
                      .toList()
                    ..sort((a, b) => -a.writeDate.compareTo(b.writeDate));
                  date = g.isNotEmpty ? g.first.date : DateTime.now();
                }

                calculatorProvider.addGhost(Grade(
                  id: _randomId(),
                  date: date,
                  writeDate: date,
                  description: "Ghost Grade".i18n,
                  value: GradeValue(newValue, "", "", newWeight),
                  teacher: Teacher.fromString("Ghost"),
                  type: GradeType.ghost,
                  form: "",
                  subject: widget.subject ??
                      GradeSubject(
                        id: _randomId(),
                        category: Category(id: _randomId()),
                        name: 'All',
                      ),
                  mode: Category.fromJson({}),
                  seenDate: DateTime(0),
                  groupId: "",
                ));
              },
              child: Text(
                "Add Grade".i18n,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _randomId() => Random().nextInt(1000000000).toString();
}

/// The made-up grades added in this calculator session, so it's visible
/// what changed the average; tap one to take it back out.
class _AddedGrades extends StatelessWidget {
  const _AddedGrades(
      {required this.ghosts, required this.onRemove, required this.onRemoveAll});

  final List<Grade> ghosts;
  final ValueChanged<Grade> onRemove;
  final VoidCallback onRemoveAll;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55);
    // Same grade + same weight = one chip with a count ("2 ×3"), so many
    // added grades still fit; tapping takes one away (the newest).
    final groups = <String, List<Grade>>{};
    for (final g in ghosts) {
      groups.putIfAbsent("${g.value.value}|${g.value.weight}", () => []).add(g);
    }
    final keys = groups.keys.toList()
      ..sort((a, b) {
        final ga = groups[a]!.first.value, gb = groups[b]!.first.value;
        final v = gb.value.compareTo(ga.value);
        return v != 0 ? v : ga.weight.compareTo(gb.weight);
      });
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(
          child: Text("added".i18n,
              style: TextStyle(
                  fontSize: 12, fontWeight: FontWeight.w600, color: muted)),
        ),
        // 44pt tap target, small visible icon
        Semantics(
          button: true,
          label: "remove_all".i18n,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onRemoveAll,
            child: SizedBox(
              width: 44,
              height: 32,
              child: Align(
                alignment: Alignment.centerRight,
                child: Icon(Icons.delete_outline_rounded,
                    size: 22, color: Theme.of(context).colorScheme.secondary),
              ),
            ),
          ),
        ),
      ]),
      const SizedBox(height: 6),
      SizedBox(
        height: 36,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: keys.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final list = groups[keys[i]]!;
            final g = list.last;
            final color = gradeColor(
                context: context, value: g.value.value.toDouble());
            final weight = g.value.weight;
            final small = TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: color);
            return GestureDetector(
              onTap: () => onRemove(g),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text("${g.value.value}",
                      style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: color)),
                  if (weight != 100) Text(" · $weight%", style: small),
                  if (list.length > 1) Text("  ${list.length}×", style: small),
                  const SizedBox(width: 6),
                  Icon(
                      list.length > 1
                          ? Icons.remove_rounded
                          : Icons.close_rounded,
                      size: 15,
                      color: color),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }
}
