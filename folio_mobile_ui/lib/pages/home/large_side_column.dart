import 'package:flutter/material.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio_mobile_ui/pages/home/home_widgets.dart';
import 'package:folio_mobile_ui/screens/navigation/large_layout.dart';

/// Right column on a tablet held sideways, beside the home feed and the
/// one-column pages: today's lessons, upcoming exams, homework, average.
class LargeSideColumn extends StatelessWidget {
  const LargeSideColumn({super.key, this.showToday = true});

  /// Off beside the timetable, which shows the lessons itself.
  final bool showToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: kSideColumnWidth,
      child: Theme(
        // the cards' surfaceContainerLow almost vanishes on the page here;
        // match the feed rows instead
        data: theme.copyWith(
          colorScheme: theme.colorScheme.copyWith(
            surfaceContainerLow: isGlassTheme(context)
                ? theme.colorScheme.surface
                : theme.colorScheme.surfaceContainer,
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: ListView(
            primary: false,
            padding: EdgeInsets.fromLTRB(
              8,
              24 + MediaQuery.paddingOf(context).top,
              24,
              24,
            ),
            children: [
              if (showToday) ...const [
                TimetableTodayWidget(),
                SizedBox(height: 12),
              ],
              const ExamListWidget(),
              const SizedBox(height: 12),
              const HomeworkListWidget(),
              const SizedBox(height: 12),
              const GradeAverageWidget(),
            ],
          ),
        ),
      ),
    );
  }
}
