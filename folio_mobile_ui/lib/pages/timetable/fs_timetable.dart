import 'dart:io';

import 'package:collection/collection.dart';
import 'package:folio/helpers/subject.dart';
import 'package:folio/helpers/timetable_labels.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio_kreta_api/controllers/timetable_controller.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_mobile_ui/common/empty.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio/utils/format.dart';
import 'package:intl/intl.dart';
import 'package:i18n_extension/i18n_extension.dart';
import 'package:provider/provider.dart';
import 'package:folio/ui/widgets/lesson/lesson_tile.i18n.dart';

class FSTimetable extends StatefulWidget {
  const FSTimetable({super.key, required this.controller});

  final TimetableController controller;

  @override
  State<FSTimetable> createState() => _FSTimetableState();
}

class _FSTimetableState extends State<FSTimetable> {
  late SettingsProvider settings;

  @override
  void initState() {
    super.initState();

    SystemChrome.setPreferredOrientations([
      // it's different on the fruit platform
      Platform.isIOS
          ? DeviceOrientation.landscapeRight
          : DeviceOrientation.landscapeLeft,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ));
  }

  @override
  Widget build(BuildContext context) {
    settings = Provider.of<SettingsProvider>(context);

    if (widget.controller.days == null || widget.controller.days!.isEmpty) {
      return const Center(child: Empty());
    }

    // Only days that have real lessons get a column.
    final days = widget.controller.days!
        .map((d) => d.where((l) => l.subject.id != "" || l.isEmpty).toList())
        .where((d) => d.isNotEmpty)
        .toList();
    if (days.isEmpty) return const Center(child: Empty());

    final int lessonRows = lessonRowCount(days);
    final hasZero = days.expand((d) => d).any((l) => l.lessonIndex == "0");
    final firstRow = hasZero ? 0 : 1;
    final rows = [for (int i = firstRow; i <= lessonRows; i++) i];

    final scheme = Theme.of(context).colorScheme;
    final text = AppColors.of(context).text;
    final now = DateTime.now();
    final locale = I18n.of(context).locale.languageCode;

    // Everything fits on one screen, no scrolling: the rows share the height.
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8.0, 6.0, 12.0, 8.0),
          child: LayoutBuilder(builder: (context, box) {
            const headerH = 40.0;
            const numW = 40.0;
            const gap = 4.0;
            final rowH = (box.maxHeight - headerH) / rows.length;
            final colW = (box.maxWidth - numW) / days.length;
            final nameSize = rowH >= 44.0 ? 13.5 : 12.0;
            // What the text can use of a cell, and what it needs: a two-line
            // subject with the room under it, or else the room beside it.
            const padV = 2.0;
            final innerH = rowH - gap - 2 * padV;
            final scaler = MediaQuery.textScalerOf(context);
            final nameLineH = scaler.scale(nameSize) * 1.15;
            final roomLineH = scaler.scale(11.0) * 1.3;
            final showRoom = innerH >= 2 * nameLineH + roomLineH;
            final sideLines = innerH >= 2 * nameLineH ? 2 : 1;

            Widget header(List<Lesson> day) {
              final date = day.first.date;
              final isToday = date.year == now.year &&
                  date.month == now.month &&
                  date.day == now.day;
              return Container(
                margin: const EdgeInsets.all(gap / 2),
                alignment: Alignment.center,
                decoration: isToday
                    ? BoxDecoration(
                        color: scheme.secondary.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(12.0),
                      )
                    : null,
                child: Text(
                  DateFormat("EEEE", locale).format(date).capital(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.0,
                    fontWeight: FontWeight.w700,
                    color: isToday ? scheme.secondary : text,
                  ),
                ),
              );
            }

            Widget cell(Lesson? lsn) {
              if (lsn == null) return const SizedBox.shrink();
              if (lsn.isEmpty) {
                return Container(
                  margin: const EdgeInsets.all(gap / 2),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10.0),
                    border: Border.all(color: text.withValues(alpha: .08)),
                  ),
                  alignment: Alignment.center,
                  child: Text("empty".i18n,
                      style: TextStyle(
                          fontSize: 11.0, color: text.withValues(alpha: .35))),
                );
              }
              final isCurrent =
                  lsn.start.isBefore(now) && lsn.end.isAfter(now);
              final isCancelled = lsn.status?.name == "Elmaradt";
              final color = SubjectIcon.colorOf(lsn.subject);
              return Container(
                margin: const EdgeInsets.all(gap / 2),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: isCurrent
                      ? scheme.secondaryContainer
                      : scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(10.0),
                  border: color == null
                      ? null
                      : Border(left: BorderSide(color: color, width: 3.5)),
                ),
                padding: const EdgeInsets.fromLTRB(8.0, padV, 6.0, padV),
                child: !showRoom
                    // Short row: subject and room side by side.
                    ? Row(children: [
                        Expanded(child: _name(lsn, nameSize, isCurrent,
                            isCancelled, scheme, text, sideLines)),
                        if (lsn.room.trim().isNotEmpty) ...[
                          const SizedBox(width: 6.0),
                          ConstrainedBox(
                            constraints:
                                BoxConstraints(maxWidth: colW * .4),
                            child: Text(lsn.room.trim(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                    fontSize: 11.0,
                                    color: lsn.substituteTeacher != null
                                        ? Colors.orange
                                        : text.withValues(alpha: .5))),
                          ),
                        ],
                      ])
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Flexible(
                      child: Text(
                        lsn.subject.renamedTo ?? lsn.subject.name.capital(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: nameSize,
                          height: 1.15,
                          fontWeight: FontWeight.w600,
                          color: isCurrent
                              ? scheme.onSecondaryContainer
                              : text.withValues(alpha: isCancelled ? .4 : .92),
                          decoration:
                              isCancelled ? TextDecoration.lineThrough : null,
                          fontStyle: lsn.subject.isRenamed &&
                                  settings.renamedSubjectsItalics
                              ? FontStyle.italic
                              : null,
                        ),
                      ),
                    ),
                    if (lsn.room.trim().isNotEmpty)
                      Text(
                        lsn.substituteTeacher != null
                            ? "${lsn.room.trim()} · ${"substitution_note".i18n}"
                            : lsn.room.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.0,
                          height: 1.3,
                          color: lsn.substituteTeacher != null
                              ? Colors.orange
                              : text.withValues(alpha: .5),
                        ),
                      ),
                  ],
                ),
              );
            }

            return Column(
              children: [
                SizedBox(
                  height: headerH,
                  child: Row(children: [
                    SizedBox(
                      width: numW,
                      child: IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ),
                    for (final day in days)
                      SizedBox(width: colW, child: header(day)),
                  ]),
                ),
                for (final r in rows)
                  SizedBox(
                    height: rowH,
                    child: Row(children: [
                      SizedBox(
                        width: numW,
                        child: Text(
                          "$r.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w700,
                            color: scheme.secondary,
                          ),
                        ),
                      ),
                      for (final day in days)
                        SizedBox(
                          width: colW,
                          height: rowH,
                          child: cell(day.firstWhereOrNull(
                              (e) => e.lessonIndex == r.toString())),
                        ),
                    ]),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _name(Lesson lsn, double size, bool isCurrent, bool isCancelled,
          ColorScheme scheme, Color text, int maxLines) =>
      Text(
        lsn.subject.renamedTo ?? lsn.subject.name.capital(),
        maxLines: maxLines,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: size,
          height: 1.15,
          fontWeight: FontWeight.w600,
          color: isCurrent
              ? scheme.onSecondaryContainer
              : text.withValues(alpha: isCancelled ? .4 : .92),
          decoration: isCancelled ? TextDecoration.lineThrough : null,
          fontStyle: lsn.subject.isRenamed && settings.renamedSubjectsItalics
              ? FontStyle.italic
              : null,
        ),
      );
}
