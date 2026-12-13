import 'dart:io';
import 'dart:math' as math;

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

    final days = widget.controller.days!;
    final everyLesson = days.expand((x) => x).toList();
    everyLesson.sort((a, b) => a.start.compareTo(b.start));

    final int lessonRows = lessonRowCount(days);

    const prefixw = 45;
    const padding = prefixw + 6 * 2;
    final colw = (MediaQuery.of(context).size.width - padding) / days.length;

    return Scaffold(
      // appBar: AppBar(
      //   surfaceTintColor: Theme.of(context).scaffoldBackgroundColor,
      //   leading: BackButton(color: AppColors.of(context).text),
      //   shadowColor: Colors.transparent,
      // ),
      // Everything fits on one screen, no scrolling: the rows share the
      // height, and on a short row the room line is left out.
      body: SafeArea(
        child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 8.0),
        child: LayoutBuilder(builder: (context, box) {
        const headerH = 32.0;
        // No row for a 0. lesson if the week has none.
        final hasZero = everyLesson.any((l) =>
            l.lessonIndex == "0" && (l.subject.id != "" || l.isEmpty));
        final rowCount = lessonRows + (hasZero ? 1 : 0);
        final rowH = (box.maxHeight - headerH) / math.max(rowCount, 1);
        final showRoom = rowH >= 38.0;
        final fontSize = (rowH * (showRoom ? 0.34 : 0.5)).clamp(10.0, 14.0);
        final iconSize = fontSize + 3.0;

        Widget rowAt(int index) {
          List<Widget> columns = [];
          for (int dayIndex = -1; dayIndex < days.length; dayIndex++) {
            if (dayIndex == -1) {
              if (index >= 1) {
                columns.add(SizedBox(
                  width: prefixw.toDouble(),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(
                      "${index - 1}.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: fontSize,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).colorScheme.secondary,
                      ),
                    ),
                  ),
                ));
              } else {
                columns.add(
                  SizedBox(
                    width: prefixw.toDouble(),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: const Icon(Icons.close_rounded),
                      ),
                    ),
                  ),
                );
              }
              continue;
            }

            final lessons = days[dayIndex]
                .where((l) => l.subject.id != "" || l.isEmpty)
                .toList();

            if (lessons.isEmpty) continue;

            if (index == 0 && dayIndex >= 0) {
              // if (index == 0 || dayIndex >=0) {
              columns.add(
                SizedBox(
                  width: colw,
                  child: Text(
                    DateFormat("EEEE", I18n.of(context).locale.languageCode)
                        .format(lessons.first.date)
                        .capital(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18.0,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              );
              continue;
            }

            Lesson? lsn = lessons.firstWhereOrNull(
                (e) => e.lessonIndex == (index - 1).toString());

            if (lsn == null) {
              columns.add(SizedBox(width: colw));
              continue;
            }

            if (lsn.isEmpty) {
              columns.add(
                SizedBox(
                  width: colw,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.block_rounded,
                        size: iconSize,
                        color: AppColors.of(context).text.withValues(alpha: .3),
                      ),
                      const SizedBox(width: 8.0),
                      Text(
                        "Lyukas óra",
                        style: TextStyle(
                          fontSize: fontSize,
                          color:
                              AppColors.of(context).text.withValues(alpha: .3),
                        ),
                      ),
                    ],
                  ),
                ),
              );
              continue;
            }

            // print(lessons.map((e) => e.name + '---' + e.lessonIndex));
            // print(lessons[lessonIndex].name +
            //     '---' +
            //     index.toString() +
            //     '_' +
            //     lessonIndex.toString());
            // print(lessonIndex);

            // if (lsnIndx != 1 && index - 2 >= 0) {
            //   lsn = lessons[index - 2];
            // }
            // if (index > 1 && lsnIndx > 0) {
            //   lsn = lessons[lessonIndex - 1];
            // }

            columns.add(
              SizedBox(
                width: colw,
                child: Padding(
                  padding: const EdgeInsets.only(left: 4.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            SubjectIcon.resolveVariant(
                              context: context,
                              subject: lsn.subject,
                            ),
                            size: iconSize,
                            color: SubjectIcon.colorOf(lsn.subject) ??
                                AppColors.of(context)
                                    .text
                                    .withValues(alpha: .7),
                          ),
                          const SizedBox(width: 8.0),
                          Expanded(
                            child: Text(
                              lsn.subject.renamedTo ??
                                  lsn.subject.name.capital(),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: fontSize,
                                fontStyle: lsn.subject.isRenamed &&
                                        settings.renamedSubjectsItalics
                                    ? FontStyle.italic
                                    : null,
                              ),
                              overflow: TextOverflow.clip,
                              softWrap: false,
                            ),
                          ),
                          const SizedBox(width: 15),
                        ],
                      ),
                      if (showRoom)
                      Padding(
                        padding: EdgeInsets.only(left: iconSize + 8.0),
                        child: Text(
                          lsn.room,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: fontSize - 1.0,
                            color: AppColors.of(context)
                                .text
                                .withValues(alpha: .5),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: columns,
          );
        }

        return Column(
          children: [
            for (int index = 0; index < lessonRows + 2; index++)
              if (index != 1 || hasZero)
              SizedBox(
                height: index == 0 ? headerH : rowH,
                child: ClipRect(child: rowAt(index)),
              ),
          ],
        );
        }),
        ),
      ),
    );
  }
}
