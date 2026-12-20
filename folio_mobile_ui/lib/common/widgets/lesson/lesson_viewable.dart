import 'package:flutter/services.dart';
import 'package:folio/utils/presentation.dart';
import 'package:folio/models/subject_extras.dart';
import 'package:folio/helpers/hidden_lessons.dart';
import 'package:folio_kreta_api/providers/timetable_provider.dart';
import 'package:i18n_extension/i18n_extension.dart' show I18n;
import 'package:flutter_svg/svg.dart';
import 'package:vector_graphics/vector_graphics_compat.dart'
    show RenderingStrategy;
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/helpers/subject.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio/theme/colors/utils.dart';
import 'package:folio/utils/format.dart';
import 'package:folio_kreta_api/models/exam.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/providers/exam_provider.dart';
import 'package:folio_mobile_ui/common/bottom_sheet_menu/rounded_bottom_sheet.dart';
import 'package:folio_mobile_ui/common/round_border_icon.dart';
import 'package:folio/ui/widgets/lesson/lesson_tile.dart';
import 'package:flutter/material.dart';
import 'package:folio_mobile_ui/common/custom_snack_bar.dart';
import 'package:folio/theme/glass.dart';
import 'lesson_view.i18n.dart';

class LessonViewable extends StatefulWidget {
  const LessonViewable(
    this.lesson, {
    super.key,
    this.swapDesc = false,
    required this.customDesc,
    this.showSubTiles = true,
    this.fill = false,
  });

  final Lesson lesson;
  final bool swapDesc;
  final String customDesc;
  final bool showSubTiles;
  final bool fill;

  @override
  State<LessonViewable> createState() => LessonViewableState();
}

class LessonViewableState extends State<LessonViewable> {
  final _descTxt = TextEditingController();

  late UserProvider user;
  late DatabaseProvider databaseProvider;

  @override
  Widget build(BuildContext context) {
    user = Provider.of<UserProvider>(context, listen: false);
    databaseProvider = Provider.of<DatabaseProvider>(context, listen: false);

    if (widget.customDesc.replaceAll(' ', '') != '' &&
        widget.customDesc != widget.lesson.description) {
      _descTxt.text = widget.customDesc;
    }

    Lesson lsn = widget.lesson;
    lsn.description = widget.customDesc;

    final isEmpty = lsn.subject.id == '' || lsn.isEmpty;
    return LessonTile(
      lsn,
      swapDesc: widget.swapDesc,
      showSubTiles: widget.showSubTiles,
      fill: widget.fill,
      onTap: isEmpty
          ? null
          : () => TimetableLessonPopup.show(context: context, lesson: lsn),
      // Hiding is on long press only, so it can't be hit by accident while
      // just looking at a lesson.
      onLongPress: isEmpty
          ? null
          : () {
              HapticFeedback.mediumImpact();
              showRoundedModalBottomSheet(
                context,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                        child: Text(
                          hiddenLessonLabel(lsn, I18n.locale.languageCode),
                          style: const TextStyle(
                              fontSize: 17.0, fontWeight: FontWeight.w700),
                        ),
                      ),
                      _HideLessonButton(lesson: lsn, outsideContext: context),
                    ],
                  ),
                ),
              );
            },
    );
  }

  void saveLesson() async {
    Map<String, String> lessonDesc = await databaseProvider.userQuery
        .getCustomLessonDescriptions(userId: user.id!);

    lessonDesc[widget.lesson.id] = _descTxt.text;

    if (_descTxt.text.replaceAll(' ', '') == '') {
      lessonDesc.remove(widget.lesson.id);
    }

    // ignore: use_build_context_synchronously
    await databaseProvider.userStore
        .storeCustomLessonDescriptions(lessonDesc, userId: user.id!);
  }
}

class TimetableLessonPopup extends StatelessWidget {
  const TimetableLessonPopup({
    super.key,
    required this.lesson,
    required this.outsideContext,
  });

  final Lesson lesson;
  final BuildContext outsideContext;

  static void show({
    required BuildContext context,
    required Lesson lesson,
  }) =>
      showRoundedModalBottomSheet(
        context,
        child: TimetableLessonPopup(
          lesson: lesson,
          outsideContext: context,
        ),
        showHandle: false,
      );

  // IconData _getIcon() => _featureLevels[feature] == PremiumFeatureLevel.cap
  //     ? FilcIcons.kupak
  //     : _featureLevels[feature] == PremiumFeatureLevel.ink
  //         ? FilcIcons.tinta
  //         : FilcIcons.tinta;
  // Color _getColor(BuildContext context) =>
  //     _featureLevels[feature] == PremiumFeatureLevel.gold
  //         ? const Color(0xFFC89B08)
  //         : Theme.of(context).brightness == Brightness.light
  //             ? const Color(0xff691A9B)
  //             : const Color(0xffA66FC8);
  // String? _getAsset() => _featureAssets[feature];

  @override
  Widget build(BuildContext context) {
    Exam? lessonExam;

    if (lesson.exam != "") {
      Exam exam = Provider.of<ExamProvider>(context, listen: false)
          .exams
          .firstWhere((t) => t.id == lesson.exam,
              orElse: () => Exam.fromJson({}));
      if (exam.id != "") {
        lessonExam = exam;
      }
    }

    return Container(
      decoration: BoxDecoration(
        color: popupBackground(context),
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(12.0),
        ),
      ),
      child: Stack(
        children: [
          Stack(
            children: [
              popupArtFade(
                context,
                stops: const [0.0, 0.3, 0.6, 0.95],
                child: SvgPicture.asset(
                  // "assets/svg/mesh_bg.svg",
                  SubjectBooklet.resolveVariant(
                      context: context, subject: lesson.subject),
                  // ignore: deprecated_member_use
                  color: ColorsUtils()
                      .fade(context, Theme.of(context).colorScheme.secondary,
                          darkenAmount: 0.1, lightenAmount: 0.1)
                      .withValues(alpha: 0.33),
                  width: MediaQuery.of(context).size.width,
                  renderingStrategy: RenderingStrategy.raster,
                ),
              ),
              Container(
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12.0),
                  ),
                  gradient: LinearGradient(
                    colors: [
                      popupBackground(context),
                      popupBackground(context).withValues(alpha: 0.1),
                      popupBackground(context).withValues(alpha: 0.1),
                      popupBackground(context),
                    ],
                    stops: const [0.0, 0.3, 0.6, 0.95],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                width: MediaQuery.of(context).size.width,
                height: 200.0,
              ),
            ],
          ),
          SizedBox(
            width: MediaQuery.of(context).size.width,
            child: Padding(
              padding: const EdgeInsets.all(18.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(
                        2.0,
                      ),
                    ),
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: ColorsUtils()
                            .fade(context,
                                Theme.of(context).colorScheme.secondary,
                                darkenAmount: 0.1, lightenAmount: 0.1)
                            .withValues(alpha: 0.33),
                        borderRadius: BorderRadius.circular(
                          2.0,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(
                    height: 38.0,
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(50.0),
                    ),
                    child: RoundBorderIcon(
                      color: ColorsUtils()
                          .darken(
                            Theme.of(context).colorScheme.secondary,
                            amount: 0.1,
                          )
                          .withValues(alpha: 0.9),
                      width: 1.5,
                      padding: 10.0,
                      icon: Icon(
                        SubjectIcon.resolveVariant(
                            context: context, subject: lesson.subject),
                        size: 32.0,
                        color: SubjectIcon.colorOf(lesson.subject) ??
                            ColorsUtils()
                            .darken(
                              Theme.of(context).colorScheme.secondary,
                              amount: 0.1,
                            )
                            .withValues(alpha: 0.8),
                      ),
                    ),
                  ),
                  const SizedBox(
                    height: 55.0,
                  ),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(12.0),
                        bottom: Radius.circular(6.0),
                      ),
                    ),
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${DateFormat('H:mm').format(lesson.start)} - ${DateFormat('H:mm').format(lesson.end)}',
                              style: TextStyle(
                                color: AppColors.of(context)
                                    .text
                                    .withValues(alpha: 0.85),
                                fontSize: 14.0,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(
                              width: 8.0,
                            ),
                            Container(
                              width: lesson.room.length > 20 ? 111 : null,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 5.5, vertical: 3.0),
                              decoration: BoxDecoration(
                                color: Theme.of(context)
                                    .colorScheme
                                    .tertiary
                                    .withValues(alpha: .15),
                                borderRadius: BorderRadius.circular(10.0),
                              ),
                              child: Text(
                                lesson.room,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  height: 1.1,
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .secondary
                                      .withValues(alpha: .9),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(
                          height: 12.0,
                        ),
                        Text(
                          lesson.subject.isRenamed &&
                                  Provider.of<SettingsProvider>(context,
                                          listen: false)
                                      .renamedSubjectsEnabled
                              ? lesson.subject.renamedTo!
                              : lesson.subject.name.capital(),
                          style: TextStyle(
                            color: AppColors.of(context).text,
                            fontSize: 20.0,
                            fontWeight: FontWeight.w700,
                            fontStyle: Provider.of<SettingsProvider>(context,
                                            listen: false)
                                        .renamedSubjectsItalics &&
                                    lesson.subject.isRenamed
                                ? FontStyle.italic
                                : null,
                          ),
                        ),
                        const SizedBox(
                          height: 8.0,
                        ),
                        Text(
                          Presentation.teacher((lesson.substituteTeacher == null ||
                                      lesson.substituteTeacher!.name == "")
                                  ? (lesson.teacher.isRenamed
                                      ? lesson.teacher.renamedTo
                                      : lesson.teacher.name)
                                  : (lesson.substituteTeacher!.isRenamed
                                      ? lesson.substituteTeacher!.renamedTo
                                      : lesson.substituteTeacher!.name)),
                          style: TextStyle(
                            color: AppColors.of(context)
                                .text
                                .withValues(alpha: 0.9),
                            fontSize: 14.0,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (lesson.description.replaceAll(' ', '') != '')
                    const SizedBox(
                      height: 6.0,
                    ),
                  if (lesson.description.replaceAll(' ', '') != '')
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6.0),
                          bottom: Radius.circular(6.0),
                        ),
                      ),
                      padding: const EdgeInsets.all(14.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lesson.description,
                            style: TextStyle(
                              color: AppColors.of(context)
                                  .text
                                  .withValues(alpha: 0.9),
                              fontSize: 14.0,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(
                    height: 6.0,
                  ),
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      borderRadius: BorderRadius.vertical(
                        top: const Radius.circular(6.0),
                        bottom: lesson.exam != ''
                            ? const Radius.circular(6.0)
                            : const Radius.circular(12.0),
                      ),
                    ),
                    padding: const EdgeInsets.all(14.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${'year_index'.i18n}: ${lesson.lessonYearIndex ?? '?'}',
                          style: TextStyle(
                            color: AppColors.of(context)
                                .text
                                .withValues(alpha: 0.9),
                            fontSize: 14.0,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (lesson.exam != '')
                    const SizedBox(
                      height: 6.0,
                    ),
                  if (lesson.exam != '' && lessonExam != null)
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.surface,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(6.0),
                            bottom: Radius.circular(12.0)),
                      ),
                      padding: const EdgeInsets.all(14.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.insert_drive_file_rounded,
                                size: 20.0,
                              ),
                              const SizedBox(
                                width: 10.0,
                              ),
                              SizedBox(
                                width: MediaQuery.of(context).size.width * 0.5,
                                child: Text(
                                  lessonExam.description.capital(),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.of(context)
                                        .text
                                        .withValues(alpha: 0.9),
                                    fontSize: 16.0,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Flexible(
                            child: Text(
                              lessonExam.mode?.description ?? 'Dolgozat',
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.of(context)
                                    .text
                                    .withValues(alpha: 0.85),
                                fontSize: 14.0,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  // const SizedBox(
                  //   height: 24.0,
                  // ),
                  // GestureDetector(
                  //   onTap: () async {
                  //     ReverseSearch.getSubjectByLesson(lesson, context)
                  //         .then((subject) {
                  //       if (subject != null) {
                  //         GradesPage.jump(outsideContext, subject: subject);
                  //       } else {
                  //         ScaffoldMessenger.of(context)
                  //             .showSnackBar(CustomSnackBar(
                  //           content: Text("Cannot find subject".i18n,
                  //               style: const TextStyle(color: Colors.white)),
                  //           backgroundColor: AppColors.of(context).red,
                  //           context: context,
                  //         ));
                  //       }
                  //     });
                  //   },
                  //   child: Container(
                  //     width: double.infinity,
                  //     decoration: BoxDecoration(
                  //       color: Theme.of(context).colorScheme.surface,
                  //       borderRadius: BorderRadius.circular(12.0),
                  //     ),
                  //     padding: const EdgeInsets.all(16.0),
                  //     child: Column(
                  //       crossAxisAlignment: CrossAxisAlignment.center,
                  //       children: [
                  //         Text(
                  //           'view_subject'.i18n,
                  //           style: TextStyle(
                  //             color:
                  //                 AppColors.of(context).text.withValues(alpha: 0.9),
                  //             fontSize: 18.0,
                  //             fontWeight: FontWeight.w500,
                  //           ),
                  //         ),
                  //       ],
                  //     ),
                  //   ),
                  // ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}


/// "Hide every week": for lessons that are on the timetable but the student
/// doesn't go to (optional 8th lesson, English for those with a language exam).
class _HideLessonButton extends StatelessWidget {
  const _HideLessonButton({required this.lesson, required this.outsideContext});

  final Lesson lesson;
  final BuildContext outsideContext;

  @override
  Widget build(BuildContext context) {
    if (lesson.isEmpty || lesson.subject.id.isEmpty) return const SizedBox();
    return Material(
      color: Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(12.0),
      child: InkWell(
        borderRadius: BorderRadius.circular(12.0),
        onTap: () async {
          final timetable =
              Provider.of<TimetableProvider>(context, listen: false);
          final messenger = ScaffoldMessenger.of(outsideContext);
          final label = hiddenLessonLabel(lesson, I18n.locale.languageCode);
          final key = SubjectExtras.hiddenKey(lesson);
          Navigator.of(context).pop();
          await timetable.hideLesson(lesson, label);
          if (!outsideContext.mounted) return;
          messenger.showSnackBar(CustomSnackBar(
            context: outsideContext,
            content: Text("lesson_hidden".i18n.fill([label])),
            actionLabel: "undo".i18n,
            onAction: () => timetable.unhideLesson(key),
          ));
        },
        child: Padding(
          padding: const EdgeInsets.all(14.0),
          child: Row(
            children: [
              Icon(Icons.visibility_off_rounded,
                  size: 20.0,
                  color: AppColors.of(context).text.withValues(alpha: 0.75)),
              const SizedBox(width: 10.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "hide_lesson".i18n,
                      style: TextStyle(
                        color: AppColors.of(context).text.withValues(alpha: 0.9),
                        fontSize: 15.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      "hide_lesson_desc".i18n,
                      style: TextStyle(
                        color: AppColors.of(context).text.withValues(alpha: 0.55),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
