import 'package:folio/theme/glass.dart';
import 'package:folio/api/providers/update_provider.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/ui/date_widget.dart';
import 'package:folio/ui/filter/widgets/grades.dart' as grade_filter;
import 'package:folio/ui/filter/widgets/certifications.dart'
    as certification_filter;
import 'package:folio/ui/filter/widgets/messages.dart' as message_filter;
import 'package:folio/ui/filter/widgets/absences.dart' as absence_filter;
import 'package:folio/ui/filter/widgets/homework.dart' as homework_filter;
import 'package:folio/ui/filter/widgets/exams.dart' as exam_filter;
import 'package:folio/ui/filter/widgets/consulting.dart' as consulting_filter;
import 'package:folio_kreta_api/providers/consulting_provider.dart';
import 'package:folio/ui/filter/widgets/notes.dart' as note_filter;
import 'package:folio/ui/filter/widgets/events.dart' as event_filter;
import 'package:folio/ui/filter/widgets/lessons.dart' as lesson_filter;
import 'package:folio/ui/filter/widgets/update.dart' as update_filter;
import 'package:folio/ui/filter/widgets/missed_exams.dart'
    as missed_exam_filter;
import 'package:folio_kreta_api/models/week.dart';
import 'package:folio_kreta_api/providers/absence_provider.dart';
import 'package:folio_kreta_api/providers/event_provider.dart';
import 'package:folio_kreta_api/providers/exam_provider.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:folio_kreta_api/providers/homework_provider.dart';
import 'package:folio_kreta_api/providers/message_provider.dart';
import 'package:folio_kreta_api/providers/note_provider.dart';
import 'package:folio_kreta_api/providers/timetable_provider.dart';
import 'package:folio_mobile_ui/common/widgets/cretification/certification_card.dart';
import 'package:folio_mobile_ui/common/widgets/grade/new_grades.dart';
import 'package:folio_mobile_ui/common/widgets/note/note_viewable.dart';
import 'package:folio_mobile_ui/common/panel/panel.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:animated_list_plus/transitions.dart';
import 'package:provider/provider.dart';

const List<FilterType> homeFilters = [
  FilterType.all,
  FilterType.grades,
  FilterType.exams,
  FilterType.homework,
  FilterType.messages,
  FilterType.absences
];

enum FilterType {
  all,
  grades,
  newGrades,
  messages,
  absences,
  homework,
  exams,
  notes,
  events,
  lessons,
  updates,
  certifications,
  missedExams,
  consulting,
}

Future<List<DateWidget>> getFilterWidgets(FilterType activeData,
        {bool absencesNoExcused = false,
        required BuildContext context}) async =>
    getFilterWidgetsNow(activeData,
        absencesNoExcused: absencesNoExcused, context: context);

/// [getFilterWidgets] without the Future: nothing in it waits. The home page
/// builds its lists with this, so the first frame already shows them (a
/// FutureBuilder showed an empty page for one frame, then the list popped
/// in, on every rebuild).
List<DateWidget> getFilterWidgetsNow(FilterType activeData,
    {bool absencesNoExcused = false, required BuildContext context}) {
  final gradeProvider = Provider.of<GradeProvider>(context);
  final timetableProvider = Provider.of<TimetableProvider>(context);
  final messageProvider = Provider.of<MessageProvider>(context);
  final absenceProvider = Provider.of<AbsenceProvider>(context);
  final homeworkProvider = Provider.of<HomeworkProvider>(context);
  final examProvider = Provider.of<ExamProvider>(context);
  final noteProvider = Provider.of<NoteProvider>(context);
  final eventProvider = Provider.of<EventProvider>(context);
  final consultingProvider = Provider.of<ConsultingProvider>(context);
  final updateProvider = Provider.of<UpdateProvider>(context);
  final settingsProvider = Provider.of<SettingsProvider>(context);

  List<DateWidget> items = [];

  switch (activeData) {
    // All
    case FilterType.all:
      final all = <List<DateWidget>>[
        getFilterWidgetsNow(FilterType.grades, context: context),
        getFilterWidgetsNow(FilterType.lessons, context: context),
        getFilterWidgetsNow(FilterType.messages, context: context),
        getFilterWidgetsNow(FilterType.absences,
            context: context, absencesNoExcused: true),
        getFilterWidgetsNow(FilterType.homework, context: context),
        getFilterWidgetsNow(FilterType.exams, context: context),
        getFilterWidgetsNow(FilterType.certifications, context: context),
        getFilterWidgetsNow(FilterType.missedExams, context: context),
        getFilterWidgetsNow(FilterType.consulting, context: context),
      ];
      items = all.expand((x) => x).toList();

      break;

    // Grades
    case FilterType.grades:
      if (!settingsProvider.gradeOpeningFun) {
        gradeProvider.seenAll(notify: false);
      }
      items = _FilterCache.get(
          'grades',
          [
            (gradeProvider, gradeProvider.gradesVersion),
            _FilterCache.version(settingsProvider),
            gradeProvider.lastSeenDate,
          ],
          () => grade_filter.getWidgets(
              gradeProvider.grades, gradeProvider.lastSeenDate));
      if (settingsProvider.gradeOpeningFun) {
        items.addAll(
            getFilterWidgetsNow(FilterType.newGrades, context: context));
      }
      break;

    // Grades
    case FilterType.newGrades:
      items = _FilterCache.get(
          'newGrades',
          [
            (gradeProvider, gradeProvider.gradesVersion),
            _FilterCache.version(settingsProvider),
            gradeProvider.lastSeenDate,
          ],
          () => grade_filter.getNewWidgets(
              gradeProvider.grades, gradeProvider.lastSeenDate));
      break;

    // Certifications
    case FilterType.certifications:
      items = _FilterCache.get(
          'certifications',
          [(gradeProvider, gradeProvider.gradesVersion)],
          () => certification_filter.getWidgets(gradeProvider.grades));
      break;

    // Messages
    case FilterType.messages:
      items = _FilterCache.get(
          'messages',
          [
            _FilterCache.version(messageProvider),
            _FilterCache.version(noteProvider),
            _FilterCache.version(eventProvider),
          ],
          () => message_filter.getWidgets(
                messageProvider.messages,
                noteProvider.notes,
                eventProvider.events,
              ));
      break;

    // Absences
    case FilterType.absences:
      items = _FilterCache.get(
          'absences',
          [_FilterCache.version(absenceProvider), absencesNoExcused],
          () => absence_filter.getWidgets(absenceProvider.absences,
              noExcused: absencesNoExcused));
      break;

    // Homework
    case FilterType.homework:
      items = _FilterCache.get(
          'homework',
          [_FilterCache.version(homeworkProvider)],
          () => homework_filter.getWidgets(homeworkProvider.homework, context));
      break;

    // Exams
    case FilterType.exams:
      items = _FilterCache.get('exams', [_FilterCache.version(examProvider)],
          () => exam_filter.getWidgets(examProvider.exams));
      break;

    case FilterType.consulting:
      items = _FilterCache.get(
          'consulting',
          [_FilterCache.version(consultingProvider), _FilterCache.minute()],
          () => consulting_filter.getWidgets(consultingProvider.hours));
      break;

    // Notes
    case FilterType.notes:
      items = note_filter.getWidgets(noteProvider.notes);
      break;

    // Events
    case FilterType.events:
      items = event_filter.getWidgets(eventProvider.events);
      break;

    // Changed Lessons
    case FilterType.lessons:
      items = _FilterCache.get(
          'lessons',
          [_FilterCache.version(timetableProvider), _FilterCache.minute()],
          () => lesson_filter
              .getWidgets(timetableProvider.getWeek(Week.current()) ?? []));
      break;

    // Updates
    case FilterType.updates:
      if (updateProvider.available) {
        items = [update_filter.getWidget(updateProvider.update!)];
      }
      break;

    // Missed Exams
    case FilterType.missedExams:
      items = _FilterCache.get(
          'missedExams',
          [_FilterCache.version(timetableProvider), _FilterCache.minute()],
          () => missed_exam_filter
              .getWidgets(timetableProvider.getWeek(Week.current()) ?? []));
      break;
  }
  return items;
}

/// The home page rebuilds whenever any of its ~10 providers notifies, and a
/// sync makes them notify one after the other. Every rebuild made a fresh
/// tile widget for every item, so Flutter rebuilt every tile on screen each
/// time (cold start on the Redmi, 2026-12-20). A category's items are now
/// made again only when one of its own providers has notified since (or the
/// minute changed, for the ones that compare with "now"); the same widget
/// instances then let Flutter skip the tiles that did not change.
class _FilterCache {
  static final Expando<int> _versions = Expando();
  static final Expando<bool> _hooked = Expando();
  static final Map<String, (List<Object?>, List<DateWidget>)> _items = {};

  /// [n] itself and how many times it has notified since we first looked
  /// at it. [n] is part of the key because a restart (backup restore) makes
  /// new providers that count from 0 again: a count alone could match the
  /// old provider's cached items.
  static Object version(ChangeNotifier n) {
    if (_hooked[n] != true) {
      _hooked[n] = true;
      n.addListener(() => _versions[n] = (_versions[n] ?? 0) + 1);
    }
    return (n, _versions[n] ?? 0);
  }

  static int minute() =>
      DateTime.now().millisecondsSinceEpoch ~/ Duration.millisecondsPerMinute;

  /// A copy: callers sort and edit the list they get.
  static List<DateWidget> get(
      String name, List<Object?> key, List<DateWidget> Function() make) {
    final hit = _items[name];
    if (hit != null && listEquals(hit.$1, key)) return List.of(hit.$2);
    final made = make();
    _items[name] = (key, List.of(made));
    return made;
  }
}

Widget filterItemBuilder(
  BuildContext context,
  Animation<double> animation,
  Widget item,
  int index, {
  int len = 0,
  bool isAfterSeparated = false,
  bool isBeforeSeparated = false,
}) {
  final wrappedItem = SizeFadeTransition(
    curve: Curves.easeInOutCubic,
    animation: animation,
    child: item,
  );

  bool separated = item is CertificationCard || item is NewGradesSurprise;

  return item is Panel
      // Re-add & animate shadow
      ? AnimatedBuilder(
          animation: animation,
          child: wrappedItem,
          builder: (context, child) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: [
                    if (Provider.of<SettingsProvider>(context, listen: false)
                        .shadowEffect)
                      BoxShadow(
                        offset: const Offset(0, 21),
                        blurRadius: 23.0,
                        color: Theme.of(context).shadowColor.withValues(
                              alpha: Theme.of(context).shadowColor.a *
                                  CurvedAnimation(
                                    parent: CurvedAnimation(
                                        parent: animation,
                                        curve: Curves.easeInOutCubic),
                                    curve: const Interval(2 / 3, 1.0),
                                  ).value,
                            ),
                      ),
                  ],
                ),
                child: child,
              ),
            );
          })
      : (len > 0
          ? Padding(
              padding: EdgeInsets.only(
                  top: index == 0
                      ? 0.0
                      : (separated || isAfterSeparated ? 9.0 : 6.0)),
              child: Container(
                padding: item is NoteViewable
                    ? const EdgeInsets.symmetric(vertical: 8.0)
                    : const EdgeInsets.symmetric(vertical: 4.0),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius:
                      BorderRadius.circular(glassRadius(context, 16.0)),
                  border: Border.fromBorderSide(glassHairline(context)),
                ),
                child: wrappedItem,
              ),
            )
          : wrappedItem);
}
