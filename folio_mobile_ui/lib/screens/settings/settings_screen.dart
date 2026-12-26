/*
    Folio, the unofficial client for e-Kréta
    Copyright (C) 2025  Folio team

    This program is free software: you can redistribute it and/or modify
    it under the terms of the GNU Affero General Public License as
    published by the Free Software Foundation, either version 3 of the
    License, or (at your option) any later version.

    This program is distributed in the hope that it will be useful,
    but WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
    GNU Affero General Public License for more details.

    You should have received a copy of the GNU Affero General Public License
    along with this program.  If not, see <https://www.gnu.org/licenses/>.
*/

// ignore_for_file: no_leading_underscores_for_local_identifiers, use_build_context_synchronously, deprecated_member_use

import 'package:folio/helpers/auto_backup.dart';
import 'package:folio/ui/tinta_scroll_physics.dart';
import 'package:folio_mobile_ui/screens/settings/rounding_screen.dart';
import 'package:folio_mobile_ui/common/widgets/update/update_dialog.dart';
import 'package:folio_mobile_ui/common/widgets/update/preview_banner.dart';
import 'dart:io';
import 'package:share_plus/share_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:folio/helpers/grade_export.dart';

import 'package:folio/helpers/update_notifier.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/wear_provider.dart';
import 'package:folio/models/release.dart';
import 'package:i18n_extension/i18n_extension.dart';
import 'package:intl/intl.dart';
import 'package:folio/helpers/quick_actions.dart';
import 'package:folio/helpers/subject.dart';
import 'package:folio/api/providers/liveactivity/platform_channel.dart';
import 'package:folio/helpers/android_live_activity_helper.dart';
import 'package:folio/api/providers/live_card_provider.dart';
import 'package:folio/api/providers/update_provider.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/accent.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio/theme/observer.dart';
import 'package:folio/utils/format.dart';
import 'package:folio_kreta_api/providers/absence_provider.dart';
import 'package:folio_kreta_api/providers/grade_provider.dart';
import 'package:folio_kreta_api/providers/timetable_provider.dart';
import 'package:folio_kreta_api/providers/exam_provider.dart';
import 'package:folio_kreta_api/providers/homework_provider.dart';
import 'package:folio/helpers/rename_targets.dart';
import 'package:folio/helpers/calendar_sync.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio_mobile_ui/common/action_button.dart';
import 'package:folio_mobile_ui/common/panel/panel_button.dart';
import 'package:folio_mobile_ui/common/splitted_panel/splitted_panel.dart';
import 'package:folio_mobile_ui/common/widgets/update/update_viewable.dart';
import 'package:folio_mobile_ui/screens/settings/live_activity_consent_dialog.dart';
import 'package:folio_mobile_ui/screens/settings/navbar_order_screen.dart';
import 'package:folio_mobile_ui/screens/settings/privacy_view.dart';
import 'package:folio/helpers/bug_report.dart';
import 'package:folio_mobile_ui/screens/settings/settings_helper.dart';
import 'package:folio_mobile_ui/common/tinta_dialog.dart';
import 'package:folio_mobile_ui/common/tinta_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:folio_mobile_ui/screens/settings/more_tiles_screen.dart';
import 'package:folio_mobile_ui/common/ink_stroke.dart';
import 'package:flutter/services.dart';
import 'package:folio/helpers/app_icon_service.dart';
import 'package:folio_mobile_ui/screens/settings/app_icon_picker.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'settings_screen.i18n.dart';
// ignore: unused_import
import 'submenu/submenu_screen.i18n.dart' hide SettingsLocalization;
import 'package:folio_mobile_ui/common/tinta_confirm.dart';
import 'package:folio_mobile_ui/common/tinta_switch.dart';
import 'backup_actions.dart';
import 'backup_actions.i18n.dart';
import 'theme_share.dart';
import 'package:folio_mobile_ui/screens/onboarding/live_tour.dart';
import 'package:folio_mobile_ui/screens/onboarding/onboarding_screen.i18n.dart';
import 'package:folio_mobile_ui/common/adaptive_icons.dart';
import 'theme_share.i18n.dart';

class _SettingsSection {
  final String category;
  final List<String> searchTerms;
  final Widget widget;
  const _SettingsSection({
    required this.category,
    required this.searchTerms,
    required this.widget,
  });
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  SettingsScreenState createState() => SettingsScreenState();
}

class SettingsScreenState extends State<SettingsScreen>
    with SingleTickerProviderStateMixin {
  Future<Map>? futureRelease;
  String? _lastShownPairingCode;

  late UserProvider user;
  late UpdateProvider updateProvider;
  late SettingsProvider settings;

  late AnimationController _hideContainersController;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _editSubjectNameCtrl = TextEditingController();
  final TextEditingController _editTeacherNameCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ScrollController _chipScrollController = ScrollController();
  String _searchQuery = '';
  final ValueNotifier<String?> _activeNavCategoryNotifier =
      ValueNotifier<String?>('general');
  bool _themeColorOpen = false;

  final Map<String, GlobalKey> _sectionKeys = {
    'general': GlobalKey(),
    'appearance': GlobalKey(),
    'grades': GlobalKey(),
    'notifications': GlobalKey(),
    'other': GlobalKey(),
    'about': GlobalKey(),
  };

  final Map<String, GlobalKey> _chipKeys = {
    'general': GlobalKey(),
    'appearance': GlobalKey(),
    'grades': GlobalKey(),
    'notifications': GlobalKey(),
    'other': GlobalKey(),
    'about': GlobalKey(),
  };

  double? _tempCountdownMinutes;

  String _appIcon = AppIconService.auto;

  @override
  void initState() {
    super.initState();
    AppIconService.choice().then((v) {
      if (mounted) setState(() => _appIcon = v);
    });
    _hideContainersController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 200));
    _searchController.addListener(() {
      setState(() => _searchQuery = _searchController.text);
    });
    _scrollController.addListener(_updateActiveCategory);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      futureRelease = Provider.of<UpdateProvider>(context, listen: false)
          .installedVersion();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _hideContainersController.dispose();
    _searchController.dispose();
    _editSubjectNameCtrl.dispose();
    _editTeacherNameCtrl.dispose();
    _scrollController.dispose();
    _chipScrollController.dispose();
    _activeNavCategoryNotifier.dispose();
    super.dispose();
  }

  void _updateActiveCategory() {
    // If scrolled to the very bottom, force the last rendered section active.
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 80) {
      final last = _sectionKeys.keys.lastWhere(
          (k) => _sectionKeys[k]?.currentContext != null,
          orElse: () => 'about');
      if (last != _activeNavCategoryNotifier.value) {
        _haptic();
        _activeNavCategoryNotifier.value = last;
        _scrollChipIntoView(last);
      }
      return;
    }

    String? topmost;
    double topmostY = -double.maxFinite;
    for (final entry in _sectionKeys.entries) {
      final ctx = entry.value.currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null) continue;
      final dy = box.localToGlobal(Offset.zero).dy;
      if (dy <= 280 && dy > topmostY) {
        topmostY = dy;
        topmost = entry.key;
      }
    }
    if (topmost != null && topmost != _activeNavCategoryNotifier.value) {
      _haptic();
      _activeNavCategoryNotifier.value = topmost;
      _scrollChipIntoView(topmost);
    }
  }

  void _scrollChipIntoView(String catKey) {
    final chipCtx = _chipKeys[catKey]?.currentContext;
    if (chipCtx == null) return;
    Scrollable.ensureVisible(
      chipCtx,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      alignment: 0.5,
    );
  }

  void _scrollToSection(String category) {
    final ctx = _sectionKeys[category]?.currentContext;
    if (ctx == null) return;
    Scrollable.ensureVisible(
      ctx,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
      alignment: 0.0,
    ).then((_) {
      _activeNavCategoryNotifier.value = category;
    });
  }

  // ── Rename helpers ────────────────────────────────────────

  Future<void> _convertProviders() async {
    await Provider.of<GradeProvider>(context, listen: false)
        .convertBySettings();
    await Provider.of<TimetableProvider>(context, listen: false)
        .convertBySettings();
    await Provider.of<AbsenceProvider>(context, listen: false)
        .convertBySettings();
    await Provider.of<ExamProvider>(context, listen: false).convertBySettings();
    await Provider.of<HomeworkProvider>(context, listen: false)
        .convertBySettings();
    // The watch shows the same names (no-op if not paired).
    if (!mounted) return;
    Provider.of<WearProvider>(context, listen: false).syncToWatch(context);
  }

  /// Shows a scrollable list of all subjects (from grades, timetable, exams,
  /// homework and absences, so subjects without a grade show up too).
  /// Tapping one opens the rename dialog for that subject + teacher pair.
  void _showRenamePickerPopup() {
    final grades = Provider.of<GradeProvider>(context, listen: false).grades;
    final lessons = Provider.of<TimetableProvider>(context, listen: false)
        .lessons
        .values
        .expand((e) => e);
    final exams = Provider.of<ExamProvider>(context, listen: false).exams;
    final homework =
        Provider.of<HomeworkProvider>(context, listen: false).homework;
    final absences =
        Provider.of<AbsenceProvider>(context, listen: false).absences;

    final allSubjects = collectRenameTargets([
      for (final g in grades) (g.subject, g.teacher),
      for (final l in lessons) (l.subject, l.teacher),
      for (final e in exams) (e.subject, e.teacher),
      for (final h in homework) (h.subject, h.teacher),
      for (final a in absences) (a.subject, a.teacher),
    ]);

    final settingsProv = Provider.of<SettingsProvider>(context, listen: false);

    showDialog(
      context: context,
      builder: (ctx) => TintaDialog(
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(20.0))),
        insetPadding:
            const EdgeInsets.symmetric(horizontal: 24.0, vertical: 40.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20.0, 20.0, 20.0, 8.0),
              child: Row(
                children: [
                  Icon(Icons.school_outlined,
                      size: 20.0,
                      color: AppColors.of(context).text.withValues(alpha: .85)),
                  const SizedBox(width: 10.0),
                  Text(
                    "rename_both".i18n,
                    style: TextStyle(
                      fontSize: 17.0,
                      fontWeight: FontWeight.w700,
                      color: AppColors.of(context).text,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420.0),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: allSubjects.length,
                itemBuilder: (_, i) {
                  final g = allSubjects[i];
                  final subName =
                      g.subject.isRenamed && settingsProv.renamedSubjectsEnabled
                          ? g.subject.renamedTo ?? g.subject.name.capital()
                          : g.subject.name.capital();
                  final teachName =
                      g.teacher.isRenamed && settingsProv.renamedTeachersEnabled
                          ? g.teacher.renamedTo ?? g.teacher.name.capital()
                          : g.teacher.name.capital();
                  final hasTeacher = g.teacher.name.trim().isNotEmpty;
                  final isRenamed = g.subject.isRenamed ||
                      g.subject.customIcon != null ||
                      g.subject.customColor != null ||
                      (hasTeacher && g.teacher.isRenamed);
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 20.0, vertical: 2.0),
                    leading: Icon(
                      SubjectIcon.resolveVariant(
                          context: context, subject: g.subject),
                      size: 22.0,
                      color: isRenamed
                          ? Theme.of(context).colorScheme.secondary
                          : AppColors.of(context).text.withValues(alpha: .75),
                    ),
                    title: Text(
                      subName,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontStyle:
                            isRenamed && settingsProv.renamedSubjectsItalics
                                ? FontStyle.italic
                                : FontStyle.normal,
                        color:
                            AppColors.of(context).text.withValues(alpha: .95),
                      ),
                    ),
                    subtitle: !hasTeacher
                        ? null
                        : Text(
                            teachName,
                            style: TextStyle(
                              fontSize: 13.0,
                              color: AppColors.of(context)
                                  .text
                                  .withValues(alpha: .55),
                            ),
                          ),
                    trailing: isRenamed
                        ? Icon(Icons.edit_rounded,
                            size: 16.0,
                            color: Theme.of(context)
                                .colorScheme
                                .secondary
                                .withValues(alpha: .7))
                        : null,
                    onTap: () {
                      Navigator.of(ctx).pop();
                      _showEditSubjectPopup(g);
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8.0),
          ],
        ),
      ),
    );
  }

  // A blank field means "keep the original name".
  void _setRename(Map<String, String> renames, String id, String name) {
    if (name.trim().isEmpty) {
      renames.remove(id);
    } else {
      renames[id] = name.trim();
    }
  }

  /// Shows a dialog to rename the subject + teacher of a given [grade].
  void _showEditSubjectPopup(RenameTarget grade) {
    final hasTeacher = grade.teacher.name.trim().isNotEmpty;
    _editSubjectNameCtrl.text = grade.subject.renamedTo ?? '';
    _editTeacherNameCtrl.text = grade.teacher.renamedTo ?? '';

    final db = Provider.of<DatabaseProvider>(context, listen: false);
    final userProv = Provider.of<UserProvider>(context, listen: false);

    // Own icon / colour, and every room this subject is held in.
    String? pickedIcon = grade.subject.customIcon;
    int? pickedColor = grade.subject.customColor;
    final roomCtrls = <String, TextEditingController>{};
    for (final l in Provider.of<TimetableProvider>(context, listen: false)
        .lessons
        .values
        .expand((e) => e)) {
      if (l.subject.id != grade.subject.id) continue;
      final original = (l.originalRoom ?? l.room).trim();
      if (original.isEmpty || roomCtrls.containsKey(original)) continue;
      roomCtrls[original] = TextEditingController(
          text: l.room.trim() == original ? '' : l.room.trim());
    }
    final rooms = roomCtrls.keys.toList()..sort();

    Widget label(String key) => Padding(
          padding: const EdgeInsets.only(top: 14.0, bottom: 6.0),
          child: Text(
            key.i18n,
            style: TextStyle(
                fontSize: 12.0,
                fontWeight: FontWeight.w600,
                color: AppColors.of(context).text.withValues(alpha: .55)),
          ),
        );

    Future<void> saveExtras({required bool reset}) async {
      final extras = await db.userQuery.subjectExtras(userId: userProv.id!);
      final icons = Map<String, String>.of(extras.icons);
      final colors = Map<String, String>.of(extras.colors);
      final roomNames = Map<String, String>.of(extras.rooms);
      if (reset || pickedIcon == null) {
        icons.remove(grade.subject.id);
      } else {
        icons[grade.subject.id] = pickedIcon!;
      }
      if (reset || pickedColor == null) {
        colors.remove(grade.subject.id);
      } else {
        colors[grade.subject.id] = pickedColor.toString();
      }
      for (final room in rooms) {
        _setRename(roomNames, room, reset ? '' : roomCtrls[room]!.text);
      }
      await db.userStore
          .storeSubjectExtra("subject_icons", icons, userId: userProv.id!);
      await db.userStore
          .storeSubjectExtra("subject_colors", colors, userId: userProv.id!);
      await db.userStore
          .storeSubjectExtra("renamed_rooms", roomNames, userId: userProv.id!);
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => TintaAlertDialog(
          shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(18.0))),
          contentPadding: const EdgeInsets.fromLTRB(24.0, 12.0, 24.0, 0.0),
          title: Row(
            children: [
              Icon(
                pickedIcon != null
                    ? SubjectIcon.choices[pickedIcon]
                    : SubjectIcon.automaticVariant(
                        context: context, subject: grade.subject),
                size: 20.0,
                color: pickedColor != null
                    ? Color(pickedColor!)
                    : AppColors.of(context).text.withValues(alpha: .85),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  grade.subject.name.capital(),
                  style: const TextStyle(fontSize: 17.0),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              IconButton(
                onPressed: () async {
                  final subs =
                      await db.userQuery.renamedSubjects(userId: userProv.id!);
                  subs.remove(grade.subject.id);
                  await db.userStore
                      .storeRenamedSubjects(subs, userId: userProv.id!);
                  await saveExtras(reset: true);
                  if (hasTeacher) {
                    final teach = await db.userQuery
                        .renamedTeachers(userId: userProv.id!);
                    teach.remove(grade.teacher.id);
                    await db.userStore
                        .storeRenamedTeachers(teach, userId: userProv.id!);
                  }
                  await _convertProviders();
                  Navigator.of(ctx).pop();
                  setState(() {});
                },
                icon: Icon(Icons.delete_rounded,
                    size: 18.0,
                    color: AppColors.of(context).text.withValues(alpha: .55)),
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "rename_it".i18n,
                  style: TextStyle(
                      fontSize: 12.0,
                      fontWeight: FontWeight.w600,
                      color: AppColors.of(context).text.withValues(alpha: .55)),
                ),
                const SizedBox(height: 6.0),
                TextField(
                  controller: _editSubjectNameCtrl,
                  decoration: InputDecoration(
                    border: OutlineInputBorder(
                      borderSide:
                          const BorderSide(color: Colors.grey, width: 1.5),
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderSide:
                          const BorderSide(color: Colors.grey, width: 1.5),
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12.0),
                    hintText: grade.subject.name.capital(),
                    suffixIcon: IconButton(
                      icon: const Icon(Icons.close_rounded,
                          color: Colors.grey, size: 16.0),
                      onPressed: () =>
                          setS(() => _editSubjectNameCtrl.text = ''),
                    ),
                  ),
                ),
                if (hasTeacher) ...[
                  const SizedBox(height: 14.0),
                  Text(
                    "rename_te".i18n,
                    style: TextStyle(
                        fontSize: 12.0,
                        fontWeight: FontWeight.w600,
                        color:
                            AppColors.of(context).text.withValues(alpha: .55)),
                  ),
                  const SizedBox(height: 6.0),
                  TextField(
                    controller: _editTeacherNameCtrl,
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderSide:
                            const BorderSide(color: Colors.grey, width: 1.5),
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide:
                            const BorderSide(color: Colors.grey, width: 1.5),
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12.0),
                      hintText: grade.teacher.name,
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.close_rounded,
                            color: Colors.grey, size: 16.0),
                        onPressed: () =>
                            setS(() => _editTeacherNameCtrl.text = ''),
                      ),
                    ),
                  ),
                ],
                label("subject_icon"),
                SizedBox(
                  height: 44.0,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _pickChip(
                        selected: pickedIcon == null,
                        tooltip: "subject_icon_auto".i18n,
                        onTap: () => setS(() => pickedIcon = null),
                        child: Icon(
                            SubjectIcon.automaticVariant(
                                context: context, subject: grade.subject),
                            size: 20.0),
                      ),
                      for (final e in SubjectIcon.choices.entries)
                        _pickChip(
                          selected: pickedIcon == e.key,
                          onTap: () => setS(() => pickedIcon = e.key),
                          child: Icon(e.value, size: 20.0),
                        ),
                    ],
                  ),
                ),
                label("subject_color"),
                SizedBox(
                  height: 44.0,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _pickChip(
                        selected: pickedColor == null,
                        tooltip: "subject_color_none".i18n,
                        onTap: () => setS(() => pickedColor = null),
                        child: const Icon(Icons.block_rounded, size: 20.0),
                      ),
                      for (final c in SubjectIcon.colorChoices)
                        _pickChip(
                          selected: pickedColor == c,
                          onTap: () => setS(() => pickedColor = c),
                          child: Container(
                            width: 22.0,
                            height: 22.0,
                            decoration: BoxDecoration(
                                color: Color(c), shape: BoxShape.circle),
                          ),
                        ),
                    ],
                  ),
                ),
                for (final room in rooms) ...[
                  label("rename_room"),
                  TextField(
                    controller: roomCtrls[room],
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderSide:
                            const BorderSide(color: Colors.grey, width: 1.5),
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide:
                            const BorderSide(color: Colors.grey, width: 1.5),
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                      contentPadding:
                          const EdgeInsets.symmetric(horizontal: 12.0),
                      hintText: room,
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.close_rounded,
                            color: Colors.grey, size: 16.0),
                        onPressed: () => setS(() => roomCtrls[room]!.text = ''),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8.0),
              ],
            ),
          ),
          actions: [
            TextButton(
              child: Text("cancel".i18n,
                  style: const TextStyle(fontWeight: FontWeight.w500)),
              onPressed: () => Navigator.of(ctx).pop(),
            ),
            TextButton(
              child: Text("done".i18n,
                  style: const TextStyle(fontWeight: FontWeight.w500)),
              onPressed: () async {
                final subs =
                    await db.userQuery.renamedSubjects(userId: userProv.id!);
                _setRename(subs, grade.subject.id, _editSubjectNameCtrl.text);
                await db.userStore
                    .storeRenamedSubjects(subs, userId: userProv.id!);
                await saveExtras(reset: false);
                if (hasTeacher) {
                  final teach =
                      await db.userQuery.renamedTeachers(userId: userProv.id!);
                  _setRename(
                      teach, grade.teacher.id, _editTeacherNameCtrl.text);
                  await db.userStore
                      .storeRenamedTeachers(teach, userId: userProv.id!);
                }
                await _convertProviders();
                Navigator.of(ctx).pop();
                setState(() {});
              },
            ),
          ],
        ),
      ),
    ).then((_) {
      _editSubjectNameCtrl.text = '';
      _editTeacherNameCtrl.text = '';
    });
  }

  /// One round choice in the icon / colour row of the rename dialog.
  Widget _pickChip({
    required bool selected,
    required VoidCallback onTap,
    required Widget child,
    String? tooltip,
  }) {
    final accent = Theme.of(context).colorScheme.secondary;
    final chip = Padding(
      padding: const EdgeInsets.only(right: 6.0),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          width: 40.0,
          height: 40.0,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: selected
                  ? accent
                  : AppColors.of(context).text.withValues(alpha: .15),
              width: selected ? 2.5 : 1.0,
            ),
          ),
          child: child,
        ),
      ),
    );
    return tooltip == null ? chip : Tooltip(message: tooltip, child: chip);
  }

  Widget _buildSectionHeader(String catKey, String label) {
    return Padding(
      key: _sectionKeys[catKey],
      padding: const EdgeInsets.only(top: 8.0, bottom: 4.0, left: 24.0),
      child: Row(
        children: [
          Container(
            width: 3.5,
            height: 18.0,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary,
              borderRadius: BorderRadius.circular(2.0),
            ),
          ),
          const SizedBox(width: 10.0),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 13.0,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.2,
              color:
                  Theme.of(context).colorScheme.primary.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }

  /// "ma 14:32", "tegnap 21:05" or "dec. 14. 09:10".
  String _lastCheckText(DateTime at) {
    final now = DateTime.now();
    final day = DateTime(at.year, at.month, at.day);
    final today = DateTime(now.year, now.month, now.day);
    final time = DateFormat('HH:mm').format(at);
    if (day == today) return "${"notif_today".i18n} $time";
    if (day == today.subtract(const Duration(days: 1))) {
      return "${"notif_yesterday".i18n} $time";
    }
    return "${DateFormat('MMM d.', I18n.of(context).locale.toString()).format(at)} $time";
  }

  Widget _subSetting(Widget child) {
    return Container(
      margin: const EdgeInsets.only(left: 10.0),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(4.0),
      ),
      child: child,
    );
  }

  /// "Folyamatos frissítés": turning it on asks first, because it costs
  /// battery. Turning it off needs no question.
  Future<void> _setKeepAlive(bool on) async {
    if (on) {
      final ok = await showTintaConfirm(
        context,
        title: "la_keep_alive_title".i18n,
        message: "la_keep_alive_body".i18n,
        confirmLabel: "la_keep_alive_ok".i18n,
        cancelLabel: "live_activity_decline".i18n,
        fallback: (c) => AlertDialog(
          title: Text("la_keep_alive_title".i18n),
          content: Text("la_keep_alive_body".i18n),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(c).pop(false),
                child: Text("live_activity_decline".i18n)),
            TextButton(
                onPressed: () => Navigator.of(c).pop(true),
                child: Text("la_keep_alive_ok".i18n)),
          ],
        ),
      );
      if (!ok || !mounted) return;
    }
    _haptic();
    settings.update(liveActivityKeepAlive: on);
    setState(() {});
  }

  /// All grades to a CSV file (Excel / Sheets), via the share sheet.
  Future<void> _exportGrades() async {
    _haptic();
    final grades = Provider.of<GradeProvider>(context, listen: false).grades;
    if (grades.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("export_grades_empty".i18n)));
      return;
    }
    final csv = gradesCsv(grades, header: {
      for (final k in const [
        "date",
        "subject",
        "grade",
        "weight",
        "type",
        "topic",
        "teacher",
        "mid",
        "half",
        "end",
        "quarter",
        "level"
      ])
        k: "csv_$k".i18n,
    });
    final now = DateTime.now();
    final name = "${"export_grades_file".i18n}-${now.year}-"
        "${now.month.toString().padLeft(2, '0')}-"
        "${now.day.toString().padLeft(2, '0')}.csv";
    // iPad needs an anchor for the share popover.
    final box = context.findRenderObject() as RenderBox?;
    final origin =
        box == null ? null : box.localToGlobal(Offset.zero) & box.size;
    try {
      final dir = await getTemporaryDirectory();
      final file = File("${dir.path}/$name");
      await file.writeAsString(csv);
      await SharePlus.instance.share(ShareParams(
        files: [XFile(file.path, mimeType: "text/csv")],
        sharePositionOrigin: origin,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("export_grades_failed".i18n)));
    }
  }

  /// The home page greeting; empty = Tinta picks one (the usual variety).
  Future<void> _editWelcome() async {
    final ctrl = TextEditingController(
        text: welcomeFromPattern(settings.welcomeMessage,
            placeholder: "welcome_placeholder".i18n));
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => TintaAlertDialog(
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(18.0))),
        title: Text("welcome_title".i18n),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: ctrl,
              autofocus: true,
              maxLength: 50,
              decoration: InputDecoration(
                hintText: "welcome_example".i18n,
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12.0)),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12.0),
              ),
            ),
            Text(
              "welcome_hint".i18n,
              style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.of(context).text.withValues(alpha: .6)),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(""),
              child: Text("welcome_auto".i18n)),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(ctrl.text),
              child: Text("done".i18n)),
        ],
      ),
    );
    // The dialog still rebuilds the field while it fades out.
    Future.delayed(const Duration(milliseconds: 500), ctrl.dispose);
    if (result == null || !mounted) return;
    await settings.update(welcomeMessage: welcomeToPattern(result));
    if (mounted) setState(() {});
  }

  Future<void> _setCalendarSync(bool on) async {
    _haptic();
    if (!on) {
      final ok = await showTintaConfirm(
        context,
        title: "cal_off_title".i18n,
        message: "cal_off_msg".i18n,
        confirmLabel: "cal_off_confirm".i18n,
        cancelLabel: "cancel_btn".i18n,
        fallback: (c) => AlertDialog(
          title: Text("cal_off_title".i18n),
          content: Text("cal_off_short".i18n),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(c).pop(false),
                child: Text("cancel_btn".i18n)),
            TextButton(
                onPressed: () => Navigator.of(c).pop(true),
                child: Text("cal_off_confirm".i18n)),
          ],
        ),
      );
      if (!ok || !mounted) return;
      await CalendarSync.disable(settings);
      if (mounted) setState(() {});
      return;
    }
    bool ok = false;
    try {
      ok = await CalendarSync.enable(settings);
    } catch (e) {
      ok = false;
    }
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("cal_no_perm".i18n)));
      return;
    }
    setState(() {});
    final timetable = Provider.of<TimetableProvider>(context, listen: false);
    await CalendarSync.sync(
        settings, timetable.lessons.values.expand((e) => e).toList());
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text("cal_done".i18n)));
  }

  /// "Folyamatos figyelés": turning it on warns first, then asks Android
  /// not to put the app to sleep (battery optimisation).
  Future<void> _setContinuous(bool on) async {
    _haptic();
    if (on) {
      final ok = await showTintaConfirm(
        context,
        title: "cont_title".i18n,
        message: "cont_msg".i18n,
        confirmLabel: "cont_confirm".i18n,
        cancelLabel: "cancel_btn".i18n,
        fallback: (c) => AlertDialog(
          title: Text("cont_title".i18n),
          content: Text("cont_short".i18n),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(c).pop(false),
                child: Text("cancel_btn".i18n)),
            TextButton(
                onPressed: () => Navigator.of(c).pop(true),
                child: Text("cont_confirm".i18n)),
          ],
        ),
      );
      if (!ok || !mounted) return;
      await UpdateNotifier.askNoSleep();
    }
    if (!mounted) return;
    final settings = Provider.of<SettingsProvider>(context, listen: false);
    await settings.update(notificationsContinuous: on);
    await UpdateNotifier.scheduleContinuous(settings);
    if (mounted) setState(() {});
  }

  void _haptic() {
    switch (settings.vibrate) {
      case VibrationStrength.off:
        break;
      case VibrationStrength.light:
        HapticFeedback.selectionClick();
      case VibrationStrength.medium:
        HapticFeedback.lightImpact();
      case VibrationStrength.strong:
        HapticFeedback.mediumImpact();
    }
  }

  Widget _buildSliderCard({
    required IconData icon,
    required String label,
    required String valueText,
    required double value,
    required double min,
    required double max,
    int? divisions,
    required void Function(double) onChanged,
    void Function(double)? onChangeEnd,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14.0, 12.0, 8.0, 4.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(children: [
            Icon(icon,
                size: 20.0,
                color: AppColors.of(context).text.withValues(alpha: .85)),
            const SizedBox(width: 10.0),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.of(context).text.withValues(alpha: .9),
                ),
              ),
            ),
            const SizedBox(width: 8.0),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8.0, vertical: 3.0),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.secondaryContainer,
                borderRadius: BorderRadius.circular(8.0),
              ),
              child: Text(
                valueText,
                style: TextStyle(
                  fontSize: 13.0,
                  fontWeight: FontWeight.w700,
                  color: Theme.of(context).colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          ]),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 4.0,
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14.0),
            ),
            child: TintaSlider(
              value: value,
              min: min,
              max: max,
              divisions: divisions,
              activeColor: Theme.of(context).colorScheme.secondary,
              thumbColor: Theme.of(context).colorScheme.secondary,
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAppIcon() async {
    _haptic();
    final picked = await showAppIconPicker(context, _appIcon);
    if (picked == null || !mounted) return;
    setState(() => _appIcon = picked);
    // a váltás akkor történik, amikor az app a háttérbe kerül
    await AppIconService.setChoice(picked);
  }

  @override
  Widget build(BuildContext context) {
    user = Provider.of<UserProvider>(context);
    settings = Provider.of<SettingsProvider>(context);
    updateProvider = Provider.of<UpdateProvider>(context);

    final allSections = _buildAllSections(context);

    final bool isSearching = _searchQuery.isNotEmpty;

    final Map<String, List<Widget>> grouped = {
      'general': [],
      'appearance': [],
      'grades': [],
      'notifications': [],
      'other': [],
      'about': [],
    };
    final List<Widget> searchResults = [];

    // Accent-free match too, so "koszontes" finds "köszöntés".
    final query = _searchQuery.toLowerCase().specialChars();
    for (final s in allSections) {
      if (isSearching) {
        if (s.searchTerms
            .any((t) => t.toLowerCase().specialChars().contains(query))) {
          searchResults.add(s.widget);
        }
      } else {
        grouped[s.category]?.add(s.widget);
      }
    }

    final navCategories = <Map<String, dynamic>>[
      {
        'key': 'general',
        'label': 'general'.i18n,
        'icon': Icons.settings_rounded
      },
      {
        'key': 'appearance',
        'label': 'personalization'.i18n,
        'icon': Icons.visibility_rounded
      },
      {
        'key': 'grades',
        'label': 'grades'.i18n,
        'icon': Icons.bar_chart_rounded
      },
      {
        'key': 'notifications',
        'label': 'notifications_section'.i18n,
        'icon': Icons.notifications_outlined
      },
      {'key': 'other', 'label': 'other'.i18n, 'icon': Icons.more_horiz_rounded},
      {
        'key': 'about',
        'label': 'about'.i18n,
        'icon': Icons.info_outline_rounded
      },
    ];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Header (Messages-style) ───────────────────────────
          Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(28.0)),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Back button + title row
                        Padding(
                          padding:
                              const EdgeInsets.fromLTRB(20.0, 12.0, 20.0, 0.0),
                          child: Row(
                            children: [
                              Transform.translate(
                                  // keeps the old position despite the bigger tap area
                                  offset: const Offset(-5.0, 0),
                                  child: GestureDetector(
                                    behavior: HitTestBehavior.opaque,
                                    onTap: () =>
                                        Navigator.of(context).maybePop(),
                                    child: Padding(
                                        // 44pt tap target (Apple HIG); the visible button stays 34pt
                                        padding: const EdgeInsets.all(5.0),
                                        child: Container(
                                          padding: const EdgeInsets.all(8.0),
                                          decoration: BoxDecoration(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onPrimaryContainer
                                                .withValues(alpha: 0.15),
                                            borderRadius:
                                                BorderRadius.circular(12.0),
                                          ),
                                          child: Icon(
                                            Icons.arrow_back_ios_new_rounded,
                                            size: 18.0,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onPrimaryContainer,
                                          ),
                                        )),
                                  )),
                              const SizedBox(width: 2.0),
                              Expanded(
                                child: Text(
                                  "settings".i18n,
                                  style: TextStyle(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onPrimaryContainer,
                                    fontSize: 28.0,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (isSearching)
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    _searchController.clear();
                                    setState(() => _searchQuery = '');
                                  },
                                  child: Padding(
                                      // 44pt tap target (Apple HIG); the visible button stays 34pt
                                      padding: const EdgeInsets.all(5.0),
                                      child: Container(
                                        padding: const EdgeInsets.all(8.0),
                                        decoration: BoxDecoration(
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimaryContainer
                                              .withValues(alpha: 0.15),
                                          borderRadius:
                                              BorderRadius.circular(12.0),
                                        ),
                                        child: Icon(
                                          Icons.close_rounded,
                                          size: 18.0,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onPrimaryContainer,
                                        ),
                                      )),
                                ),
                            ],
                          ),
                        ),

                        // Search bar
                        Padding(
                          padding:
                              const EdgeInsets.fromLTRB(16.0, 10.0, 16.0, 14.0),
                          child: TextField(
                            controller: _searchController,
                            style: TextStyle(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer,
                            ),
                            decoration: InputDecoration(
                              hintText: "search".i18n,
                              hintStyle: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer
                                    .withValues(alpha: 0.5),
                                fontWeight: FontWeight.w400,
                              ),
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                size: 20.0,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onPrimaryContainer
                                    .withValues(alpha: 0.5),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16.0, vertical: 11.0),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14.0),
                                borderSide: BorderSide.none,
                              ),
                              filled: true,
                              fillColor: Theme.of(context)
                                  .colorScheme
                                  .onPrimaryContainer
                                  .withValues(alpha: 0.12),
                            ),
                          ),
                        ),

                        // ── Category chips (inside header, messages-style) ──
                        if (!isSearching)
                          ValueListenableBuilder<String?>(
                            valueListenable: _activeNavCategoryNotifier,
                            builder: (context, activeCategory, _) =>
                                SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              controller: _chipScrollController,
                              padding: const EdgeInsets.fromLTRB(
                                  12.0, 8.0, 12.0, 14.0),
                              child: Row(
                                children: navCategories.map((c) {
                                  final catKey = c['key'] as String;
                                  final isActive = activeCategory == catKey;
                                  return Padding(
                                    key: _chipKeys[catKey],
                                    padding: const EdgeInsets.only(right: 4.0),
                                    child: GestureDetector(
                                      onTap: () => _scrollToSection(catKey),
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 180),
                                        curve: Curves.easeOutCubic,
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 14.0, vertical: 8.0),
                                        decoration: BoxDecoration(
                                          color: isActive
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .secondary
                                                  .withValues(alpha: 0.15)
                                              : Colors.transparent,
                                          borderRadius:
                                              BorderRadius.circular(14.0),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              c['icon'] as IconData,
                                              size: 15.0,
                                              color: isActive
                                                  ? Theme.of(context)
                                                      .colorScheme
                                                      .secondary
                                                  : Theme.of(context)
                                                      .colorScheme
                                                      .onPrimaryContainer
                                                      .withValues(alpha: 0.65),
                                            ),
                                            const SizedBox(width: 6.0),
                                            Text(
                                              c['label'] as String,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: isActive
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: isActive
                                                    ? Theme.of(context)
                                                        .colorScheme
                                                        .secondary
                                                    : Theme.of(context)
                                                        .colorScheme
                                                        .onPrimaryContainer
                                                        .withValues(
                                                            alpha: 0.65),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const InkStroke(style: InkStyle.still),
              ]),

          // ── Scrollable content ────────────────────────────────
          Expanded(
            child: AnimatedBuilder(
              animation: _hideContainersController,
              builder: (context, child) => Opacity(
                opacity: 1 - _hideContainersController.value,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const TintaScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics()),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 2.0),

                        // Update banner (always at top)
                        if (!isSearching && updateProvider.available)
                          UpdateViewable(updateProvider.update!)
                        else if (!isSearching && updateProvider.preview != null)
                          PreviewBanner(
                            updateProvider.preview!,
                            onTap: () => UpdateDialog.show(
                                context, updateProvider.preview!),
                          ),

                        // Content
                        if (isSearching) ...[
                          const SizedBox(height: 8.0),
                          if (searchResults.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 32.0),
                              child: Center(
                                child: Text(
                                  '🔍',
                                  style: TextStyle(
                                    fontSize: 36.0,
                                    color: AppColors.of(context)
                                        .text
                                        .withValues(alpha: 0.25),
                                  ),
                                ),
                              ),
                            )
                          else
                            ...searchResults,
                        ] else ...[
                          if (grouped['general']!.isNotEmpty) ...[
                            _buildSectionHeader('general', 'general'.i18n),
                            ...grouped['general']!,
                          ],
                          if (grouped['appearance']!.isNotEmpty) ...[
                            _buildSectionHeader(
                                'appearance', 'personalization'.i18n),
                            ...grouped['appearance']!,
                          ],
                          if (grouped['grades']!.isNotEmpty) ...[
                            _buildSectionHeader('grades', 'grades'.i18n),
                            ...grouped['grades']!,
                          ],
                          if (grouped['notifications']!.isNotEmpty) ...[
                            _buildSectionHeader(
                                'notifications', 'notifications_section'.i18n),
                            ...grouped['notifications']!,
                          ],
                          if (grouped['other']!.isNotEmpty) ...[
                            _buildSectionHeader('other', 'other'.i18n),
                            ...grouped['other']!,
                          ],
                          if (grouped['about']!.isNotEmpty) ...[
                            _buildSectionHeader('about', 'about'.i18n),
                            ...grouped['about']!,
                          ],
                        ],

                        const SizedBox(height: 20.0),

                        // Version info
                        SafeArea(
                          top: false,
                          child: Center(
                            child: GestureDetector(
                              child: FutureBuilder<Map>(
                                future: futureRelease,
                                builder: (context, snapshot) {
                                  final version = snapshot.hasData
                                      // the "+17" build number only confused
                                      // people; it goes in bug reports
                                      ? 'v${snapshot.data!['version']}'
                                      : '...';
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12.0, vertical: 6.0),
                                    decoration: BoxDecoration(
                                      color: AppColors.of(context)
                                          .text
                                          .withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(20.0),
                                    ),
                                    child: Text(
                                      version,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall!
                                          .copyWith(
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.of(context)
                                                .text
                                                .withValues(alpha: 0.55),
                                          ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        // Kis megjegyzés: a Tinta Napló egy másik app (a névegyezés miatt)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(32, 10, 32, 0),
                          child: Text(
                            "not_tinta_naplo".i18n,
                            textAlign: TextAlign.center,
                            style:
                                Theme.of(context).textTheme.bodySmall!.copyWith(
                                      fontSize: 11.0,
                                      color: AppColors.of(context)
                                          .text
                                          .withValues(alpha: 0.4),
                                    ),
                          ),
                        ),

                        const SizedBox(height: 20.0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<_SettingsSection> _buildAllSections(BuildContext context) {
    return [
      // ── GENERAL ──────────────────────────────────────────────

      // Bell delay + Show breaks
      _SettingsSection(
        category: 'general',
        searchTerms: [
          'csengő',
          'késés',
          'bell',
          'delay',
          'harang',
          'szünet',
          'breaks',
          'szünetek'
        ],
        widget: SplittedPanel(
          padding: const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
          cardPadding: const EdgeInsets.all(4.0),
          isSeparated: false,
          children: [
            PanelButton(
              padding: const EdgeInsets.only(left: 14.0, right: 6.0),
              onPressed: () {
                SettingsHelper.bellDelay(context);
                setState(() {});
              },
              title: Text("bell_delay".i18n,
                  style: TextStyle(
                      color: AppColors.of(context).text.withValues(
                          alpha: settings.bellDelayEnabled ? .95 : .25))),
              leading: Icon(
                settings.bellDelayEnabled
                    ? Icons.notifications_rounded
                    : Icons.notifications_off_rounded,
                size: 22.0,
                color: AppColors.of(context)
                    .text
                    .withValues(alpha: settings.bellDelayEnabled ? .95 : .25),
              ),
              trailingDivider: true,
              trailing: TintaSwitch(
                onChanged: (v) {
                  _haptic();
                  settings.update(bellDelayEnabled: v);
                },
                value: settings.bellDelayEnabled,
                activeColor: Theme.of(context).colorScheme.secondary,
              ),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12.0), bottom: Radius.circular(4.0)),
            ),
            PanelButton(
              padding: const EdgeInsets.only(left: 14.0, right: 6.0),
              onPressed: () {
                settings.update(showBreaks: !settings.showBreaks);
                setState(() {});
              },
              title: Text("show_breaks".i18n,
                  style: TextStyle(
                      color: AppColors.of(context)
                          .text
                          .withValues(alpha: settings.showBreaks ? .95 : .25))),
              leading: Icon(
                  settings.showBreaks
                      ? Icons.visibility_rounded
                      : Icons.visibility_off_rounded,
                  size: 22.0,
                  color: AppColors.of(context)
                      .text
                      .withValues(alpha: settings.showBreaks ? .95 : .25)),
              trailing: TintaSwitch(
                onChanged: (v) {
                  _haptic();
                  settings.update(showBreaks: v);
                },
                value: settings.showBreaks,
                activeColor: Theme.of(context).colorScheme.secondary,
              ),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4.0), bottom: Radius.circular(12.0)),
            ),
          ],
        ),
      ),

      // Live activity (iOS only)
      if (Platform.isIOS)
        _SettingsSection(
          category: 'general',
          searchTerms: ['live activity', 'élő tevékenység', 'dinamikus'],
          widget: Padding(
            padding: EdgeInsets.zero,
            child: SplittedPanel(
              padding:
                  const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
              cardPadding: const EdgeInsets.all(4.0),
              isSeparated: true,
              children: [
                PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                  onPressed: () {
                    if (!settings.liveActivityEnabled &&
                        !settings.liveActivityConsentAccepted) {
                      LiveActivityConsentDialog.show(context)
                          .then((_) => setState(() {}));
                      return;
                    }
                    final newVal = !settings.liveActivityEnabled;
                    settings.update(liveActivityEnabled: newVal);
                    if (!newVal) {
                      PlatformChannel.endLiveActivity();
                      LiveCardProvider.serverSync.unregister();
                      LiveCardProvider.hasActivityStarted = false;
                    }
                    setState(() {});
                  },
                  title: Text("live_activity_enabled".i18n,
                      style: TextStyle(
                          color: AppColors.of(context).text.withValues(
                              alpha:
                                  settings.liveActivityEnabled ? .95 : .25))),
                  leading: Icon(Icons.show_chart_rounded,
                      size: 22.0,
                      color: AppColors.of(context).text.withValues(
                          alpha: settings.liveActivityEnabled ? .95 : .25)),
                  trailing: TintaSwitch(
                    onChanged: (v) {
                      if (v && !settings.liveActivityConsentAccepted) {
                        LiveActivityConsentDialog.show(context)
                            .then((_) => setState(() {}));
                        return;
                      }
                      _haptic();
                      settings.update(liveActivityEnabled: v);
                      if (!v) {
                        PlatformChannel.endLiveActivity();
                        LiveCardProvider.serverSync.unregister();
                        LiveCardProvider.hasActivityStarted = false;
                      }
                      setState(() {});
                    },
                    value: settings.liveActivityEnabled,
                    activeColor: Theme.of(context).colorScheme.secondary,
                  ),
                  borderRadius: BorderRadius.vertical(
                      top: const Radius.circular(12.0),
                      bottom: Radius.circular(
                          settings.liveActivityEnabled ? 4.0 : 12.0)),
                ),
                if (settings.liveActivityEnabled)
                  PanelButton(
                    padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                    onPressed: () =>
                        _setKeepAlive(!settings.liveActivityKeepAlive),
                    title: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text("la_keep_alive".i18n,
                            style: TextStyle(
                                color: AppColors.of(context).text.withValues(
                                    alpha: settings.liveActivityKeepAlive
                                        ? .95
                                        : .25))),
                        Text("la_keep_alive_sub".i18n,
                            style: TextStyle(
                                fontSize: 12.0,
                                color: AppColors.of(context)
                                    .text
                                    .withValues(alpha: .5))),
                      ],
                    ),
                    leading: Icon(Icons.bolt_rounded,
                        size: 22.0,
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.liveActivityKeepAlive ? .95 : .25)),
                    trailing: TintaSwitch(
                      onChanged: _setKeepAlive,
                      value: settings.liveActivityKeepAlive,
                      activeColor: Theme.of(context).colorScheme.secondary,
                    ),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4.0),
                        bottom: Radius.circular(12.0)),
                  ),
              ],
            ),
          ),
        ),

      // Push Notifications: master toggle + per-category
      _SettingsSection(
        category: 'notifications',
        searchTerms: [
          'push értesítés',
          'értesítések',
          'push notification',
          'notifications',
          'jegy értesítés',
          'hiányzás értesítés',
          'üzenet értesítés',
          'óra értesítés',
          'firebase',
        ],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              // Master on/off toggle (long press → Firebase registration check)
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                onPressed: () {
                  _haptic();
                  settings.update(
                      notificationsEnabled: !settings.notificationsEnabled);
                  if (settings.notificationsEnabled) {
                    UpdateNotifier.requestPermission();
                  }
                  UpdateNotifier.scheduleContinuous(settings);
                  setState(() {});
                },
                title: Text(
                  'push_notifications'.i18n,
                  style: TextStyle(
                      color: AppColors.of(context).text.withValues(
                          alpha: settings.notificationsEnabled ? .95 : .25)),
                ),
                leading: Icon(
                  settings.notificationsEnabled
                      ? Icons.notifications_rounded
                      : Icons.notifications_off_rounded,
                  size: 22.0,
                  color: AppColors.of(context).text.withValues(
                      alpha: settings.notificationsEnabled ? .95 : .25),
                ),
                trailing: TintaSwitch(
                  onChanged: (v) {
                    _haptic();
                    settings.update(notificationsEnabled: v);
                    if (v) UpdateNotifier.requestPermission();
                    UpdateNotifier.scheduleContinuous(settings);
                    setState(() {});
                  },
                  value: settings.notificationsEnabled,
                  activeColor: Theme.of(context).colorScheme.secondary,
                ),
                borderRadius: BorderRadius.vertical(
                  top: const Radius.circular(12.0),
                  bottom: Radius.circular(
                      settings.notificationsEnabled ? 4.0 : 12.0),
                ),
              ),
              if (settings.notificationsEnabled) ...[
                // Grades
                _subSetting(PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                  onPressed: () {
                    _haptic();
                    settings.update(
                        notificationsGradesEnabled:
                            !settings.notificationsGradesEnabled);
                    setState(() {});
                  },
                  title: Text(
                    'notification_grades'.i18n,
                    style: TextStyle(
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.notificationsGradesEnabled
                                ? .95
                                : .25)),
                  ),
                  leading: Icon(
                    Icons.bookmark_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(
                        alpha: settings.notificationsGradesEnabled ? .95 : .25),
                  ),
                  trailing: TintaSwitch(
                    onChanged: (v) {
                      _haptic();
                      settings.update(notificationsGradesEnabled: v);
                      setState(() {});
                    },
                    value: settings.notificationsGradesEnabled,
                    activeColor: Theme.of(context).colorScheme.secondary,
                  ),
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4.0), bottom: Radius.circular(4.0)),
                )),
                // Absences
                _subSetting(PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                  onPressed: () {
                    _haptic();
                    settings.update(
                        notificationsAbsencesEnabled:
                            !settings.notificationsAbsencesEnabled);
                    setState(() {});
                  },
                  title: Text(
                    'notification_absences'.i18n,
                    style: TextStyle(
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.notificationsAbsencesEnabled
                                ? .95
                                : .25)),
                  ),
                  leading: Icon(
                    Icons.access_time_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(
                        alpha:
                            settings.notificationsAbsencesEnabled ? .95 : .25),
                  ),
                  trailing: TintaSwitch(
                    onChanged: (v) {
                      _haptic();
                      settings.update(notificationsAbsencesEnabled: v);
                      setState(() {});
                    },
                    value: settings.notificationsAbsencesEnabled,
                    activeColor: Theme.of(context).colorScheme.secondary,
                  ),
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4.0), bottom: Radius.circular(4.0)),
                )),
                // Messages
                _subSetting(PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                  onPressed: () {
                    _haptic();
                    settings.update(
                        notificationsMessagesEnabled:
                            !settings.notificationsMessagesEnabled);
                    setState(() {});
                  },
                  title: Text(
                    'notification_messages'.i18n,
                    style: TextStyle(
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.notificationsMessagesEnabled
                                ? .95
                                : .25)),
                  ),
                  leading: Icon(
                    Icons.chat_bubble_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(
                        alpha:
                            settings.notificationsMessagesEnabled ? .95 : .25),
                  ),
                  trailing: TintaSwitch(
                    onChanged: (v) {
                      _haptic();
                      settings.update(notificationsMessagesEnabled: v);
                      setState(() {});
                    },
                    value: settings.notificationsMessagesEnabled,
                    activeColor: Theme.of(context).colorScheme.secondary,
                  ),
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4.0), bottom: Radius.circular(4.0)),
                )),
                // Lessons
                _subSetting(PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                  onPressed: () {
                    _haptic();
                    settings.update(
                        notificationsLessonsEnabled:
                            !settings.notificationsLessonsEnabled);
                    setState(() {});
                  },
                  title: Text(
                    'notification_lessons'.i18n,
                    style: TextStyle(
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.notificationsLessonsEnabled
                                ? .95
                                : .25)),
                  ),
                  leading: Icon(
                    Icons.school_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(
                        alpha:
                            settings.notificationsLessonsEnabled ? .95 : .25),
                  ),
                  trailing: TintaSwitch(
                    onChanged: (v) {
                      _haptic();
                      settings.update(notificationsLessonsEnabled: v);
                      setState(() {});
                    },
                    value: settings.notificationsLessonsEnabled,
                    activeColor: Theme.of(context).colorScheme.secondary,
                  ),
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4.0), bottom: Radius.circular(4.0)),
                )),
                // Teacher notes
                _subSetting(PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                  onPressed: () {
                    _haptic();
                    settings.update(
                        notificationsNotes: !settings.notificationsNotes);
                    setState(() {});
                  },
                  title: Text(
                    'notification_notes'.i18n,
                    style: TextStyle(
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.notificationsNotes ? .95 : .25)),
                  ),
                  leading: Icon(
                    Icons.sticky_note_2_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(
                        alpha: settings.notificationsNotes ? .95 : .25),
                  ),
                  trailing: TintaSwitch(
                    onChanged: (v) {
                      _haptic();
                      settings.update(notificationsNotes: v);
                      setState(() {});
                    },
                    value: settings.notificationsNotes,
                    activeColor: Theme.of(context).colorScheme.secondary,
                  ),
                  borderRadius: BorderRadius.vertical(
                      top: const Radius.circular(4.0),
                      bottom: const Radius.circular(4.0)),
                )),
                // "Have a nice break" after the last lesson before a break
                _subSetting(PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                  onPressed: () {
                    _haptic();
                    settings.update(
                        notificationsBreak: !settings.notificationsBreak);
                    setState(() {});
                  },
                  title: Text(
                    'notification_break'.i18n,
                    style: TextStyle(
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.notificationsBreak ? .95 : .25)),
                  ),
                  leading: Icon(
                    Icons.beach_access_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(
                        alpha: settings.notificationsBreak ? .95 : .25),
                  ),
                  trailing: TintaSwitch(
                    onChanged: (v) {
                      _haptic();
                      settings.update(notificationsBreak: v);
                      setState(() {});
                    },
                    value: settings.notificationsBreak,
                    activeColor: Theme.of(context).colorScheme.secondary,
                  ),
                  borderRadius: BorderRadius.vertical(
                      top: const Radius.circular(4.0),
                      bottom: Radius.circular(Platform.isAndroid ? 4.0 : 12.0)),
                )),
                // Android: check every few minutes instead of the usual ~15+
                if (Platform.isAndroid)
                  _subSetting(PanelButton(
                    padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                    onPressed: () =>
                        _setContinuous(!settings.notificationsContinuous),
                    title: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "cont_title".i18n,
                          style: TextStyle(
                              color: AppColors.of(context).text.withValues(
                                  alpha: settings.notificationsContinuous
                                      ? .95
                                      : .25)),
                        ),
                        Text(
                          settings.notificationsContinuous
                              ? "cont_on_sub".i18n
                              : "cont_off_sub".i18n,
                          style: TextStyle(
                              fontSize: 12.0,
                              color: AppColors.of(context)
                                  .text
                                  .withValues(alpha: .5)),
                        ),
                      ],
                    ),
                    leading: Icon(
                      Icons.bolt_rounded,
                      size: 22.0,
                      color: AppColors.of(context).text.withValues(
                          alpha: settings.notificationsContinuous ? .95 : .25),
                    ),
                    trailing: TintaSwitch(
                      onChanged: _setContinuous,
                      value: settings.notificationsContinuous,
                      activeColor: Theme.of(context).colorScheme.secondary,
                    ),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4.0),
                        bottom: Radius.circular(12.0)),
                  )),
                // When KRÉTA was last checked: shows whether the system
                // lets the background run happen at all (mainly iOS).
                FutureBuilder<DateTime?>(
                  future: UpdateNotifier.lastCheck(),
                  builder: (context, snap) => Padding(
                    padding: const EdgeInsets.fromLTRB(24.0, 8.0, 14.0, 4.0),
                    child: Text(
                      snap.data == null
                          ? "notif_last_check_never".i18n
                          : "notif_last_check"
                              .i18n
                              .replaceFirst("%s", _lastCheckText(snap.data!)),
                      style: TextStyle(
                          fontSize: 12.0,
                          color:
                              AppColors.of(context).text.withValues(alpha: .5)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),

      // Android Live Activity
      if (Platform.isAndroid)
        _SettingsSection(
          category: 'notifications',
          searchTerms: [
            'android',
            'live activity',
            'értesítés',
            'élő',
            'hyper',
            'hyperos',
            'notifikáció',
            'óra értesítés'
          ],
          widget: Padding(
            padding: EdgeInsets.zero,
            child: SplittedPanel(
              padding:
                  const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
              cardPadding: const EdgeInsets.all(4.0),
              isSeparated: false,
              children: [
                PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                  onPressed: () {
                    final newVal = !settings.androidLiveActivityEnabled;
                    settings.update(androidLiveActivityEnabled: newVal);
                    if (!newVal) {
                      AndroidLiveActivityHelper.cancel();
                      AndroidLiveActivityHelper.cancelSchedule();
                    }
                    setState(() {});
                  },
                  title: Text(
                    "android_live_activity".i18n,
                    style: TextStyle(
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.androidLiveActivityEnabled
                                ? .95
                                : .25)),
                  ),
                  leading: Icon(
                    Icons.show_chart_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(
                        alpha: settings.androidLiveActivityEnabled ? .95 : .25),
                  ),
                  trailing: TintaSwitch(
                    onChanged: (v) {
                      _haptic();
                      settings.update(androidLiveActivityEnabled: v);
                      if (!v) {
                        AndroidLiveActivityHelper.cancel();
                        AndroidLiveActivityHelper.cancelSchedule();
                      }
                      setState(() {});
                    },
                    value: settings.androidLiveActivityEnabled,
                    activeColor: Theme.of(context).colorScheme.secondary,
                  ),
                  borderRadius: BorderRadius.vertical(
                    top: const Radius.circular(12.0),
                    bottom: Radius.circular(
                        settings.androidLiveActivityEnabled ? 4.0 : 12.0),
                  ),
                ),
                if (settings.androidLiveActivityEnabled)
                  _subSetting(PanelButton(
                    leading: Icon(Icons.smartphone_rounded,
                        size: 22.0,
                        color:
                            AppColors.of(context).text.withValues(alpha: .95)),
                    title: Text('android_notification_type'.i18n,
                        style: TextStyle(
                            color: AppColors.of(context)
                                .text
                                .withValues(alpha: .95))),
                    trailing: TintaDropdown<String>(
                      value: settings.androidLiveNotificationType,
                      style: TextStyle(
                        fontSize: 14.0,
                        fontWeight: FontWeight.w500,
                        color: AppColors.of(context).text,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 'native',
                          child: Text('live_type_auto'.i18n),
                        ),
                        DropdownMenuItem(
                          value: 'wavy',
                          child: Text('live_type_wavy'.i18n),
                        ),
                        DropdownMenuItem(
                          value: 'android16',
                          child: Text('live_type_android16'.i18n),
                        ),
                        const DropdownMenuItem(
                          value: 'hyper_os',
                          child: Text('HyperOS'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        _haptic();
                        settings.update(androidLiveNotificationType: v);
                        setState(() {});
                      },
                    ),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4.0),
                        bottom: Radius.circular(12.0)),
                  )),
              ],
            ),
          ),
        ),

      // Countdown settings (only when Android live activity is enabled, or on iOS)
      if (!Platform.isAndroid || settings.androidLiveActivityEnabled)
        _SettingsSection(
          category: 'notifications',
          searchTerms: [
            'visszaszámlálás',
            'countdown',
            'értesítés',
            'tanóra',
            'szünet',
            'perccel',
            'előtte',
          ],
          widget: Padding(
            padding: EdgeInsets.zero,
            child: SplittedPanel(
              padding:
                  const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
              cardPadding: const EdgeInsets.all(4.0),
              isSeparated: false,
              children: [
                // Main toggle
                PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                  onPressed: () {
                    _haptic();
                    settings.update(
                        liveCountdownEnabled: !settings.liveCountdownEnabled);
                    setState(() {});
                  },
                  title: Text('countdown_enabled'.i18n,
                      style: TextStyle(
                          color: AppColors.of(context).text.withValues(
                              alpha:
                                  settings.liveCountdownEnabled ? .95 : .25))),
                  leading: Icon(Icons.timer_rounded,
                      size: 22.0,
                      color: AppColors.of(context).text.withValues(
                          alpha: settings.liveCountdownEnabled ? .95 : .25)),
                  trailing: TintaSwitch(
                    onChanged: (v) {
                      _haptic();
                      settings.update(liveCountdownEnabled: v);
                      setState(() {});
                    },
                    value: settings.liveCountdownEnabled,
                    activeColor: Theme.of(context).colorScheme.secondary,
                  ),
                  borderRadius: BorderRadius.vertical(
                    top: const Radius.circular(12.0),
                    bottom: Radius.circular(
                        settings.liveCountdownEnabled ? 4.0 : 12.0),
                  ),
                ),
                if (settings.liveCountdownEnabled) ...[
                  // Before lesson toggle
                  _subSetting(PanelButton(
                    padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                    onPressed: () {
                      _haptic();
                      settings.update(
                          liveCountdownBeforeLesson:
                              !settings.liveCountdownBeforeLesson);
                      setState(() {});
                    },
                    title: Text('countdown_before_lesson'.i18n,
                        style: TextStyle(
                            color: AppColors.of(context).text.withValues(
                                alpha: settings.liveCountdownBeforeLesson
                                    ? .95
                                    : .25))),
                    leading: Icon(Icons.schedule_rounded,
                        size: 22.0,
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.liveCountdownBeforeLesson
                                ? .95
                                : .25)),
                    trailing: TintaSwitch(
                      onChanged: (v) {
                        _haptic();
                        settings.update(liveCountdownBeforeLesson: v);
                        setState(() {});
                      },
                      value: settings.liveCountdownBeforeLesson,
                      activeColor: Theme.of(context).colorScheme.secondary,
                    ),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4.0),
                        bottom: Radius.circular(4.0)),
                  )),
                  // Minutes before (shown when before-lesson is enabled)
                  if (settings.liveCountdownBeforeLesson)
                    _subSetting(_buildSliderCard(
                      icon: Icons.access_time_rounded,
                      label: 'countdown_before_minutes'.i18n,
                      valueText: 'min_before'.i18n.replaceFirst(
                            '%s',
                            '${(_tempCountdownMinutes?.toInt() ?? settings.liveCountdownBeforeMinutes)}',
                          ),
                      value: _tempCountdownMinutes ??
                          settings.liveCountdownBeforeMinutes.toDouble(),
                      min: 1,
                      max: 90,
                      divisions: 89,
                      onChanged: (v) =>
                          setState(() => _tempCountdownMinutes = v),
                      onChangeEnd: (v) {
                        _haptic();
                        settings.update(liveCountdownBeforeMinutes: v.toInt());
                        setState(() => _tempCountdownMinutes = null);
                      },
                    )),
                  // During lesson toggle
                  _subSetting(PanelButton(
                    padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                    onPressed: () {
                      _haptic();
                      settings.update(
                          liveCountdownDuringLesson:
                              !settings.liveCountdownDuringLesson);
                      setState(() {});
                    },
                    title: Text('countdown_during_lesson'.i18n,
                        style: TextStyle(
                            color: AppColors.of(context).text.withValues(
                                alpha: settings.liveCountdownDuringLesson
                                    ? .95
                                    : .25))),
                    leading: Icon(Icons.menu_book_rounded,
                        size: 22.0,
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.liveCountdownDuringLesson
                                ? .95
                                : .25)),
                    trailing: TintaSwitch(
                      onChanged: (v) {
                        _haptic();
                        settings.update(liveCountdownDuringLesson: v);
                        setState(() {});
                      },
                      value: settings.liveCountdownDuringLesson,
                      activeColor: Theme.of(context).colorScheme.secondary,
                    ),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4.0),
                        bottom: Radius.circular(4.0)),
                  )),
                  // During break toggle
                  _subSetting(PanelButton(
                    padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                    onPressed: () {
                      _haptic();
                      settings.update(
                          liveCountdownDuringBreak:
                              !settings.liveCountdownDuringBreak);
                      setState(() {});
                    },
                    title: Text('countdown_during_break'.i18n,
                        style: TextStyle(
                            color: AppColors.of(context).text.withValues(
                                alpha: settings.liveCountdownDuringBreak
                                    ? .95
                                    : .25))),
                    leading: Icon(Icons.free_breakfast_rounded,
                        size: 22.0,
                        color: AppColors.of(context).text.withValues(
                            alpha:
                                settings.liveCountdownDuringBreak ? .95 : .25)),
                    trailing: TintaSwitch(
                      onChanged: (v) {
                        _haptic();
                        settings.update(liveCountdownDuringBreak: v);
                        setState(() {});
                      },
                      value: settings.liveCountdownDuringBreak,
                      activeColor: Theme.of(context).colorScheme.secondary,
                    ),
                    borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(4.0),
                        bottom: Radius.circular(12.0)),
                  )),
                ],
              ],
            ),
          ),
        ),

      // Start page (dropdown)
      _SettingsSection(
        category: 'general',
        searchTerms: ['kezdőlap', 'start page', 'kezdőoldal'],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              PanelButton(
                leading: Icon(Icons.play_arrow_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(alpha: .95)),
                title: Text('startpage'.i18n,
                    style: TextStyle(
                        color:
                            AppColors.of(context).text.withValues(alpha: .95))),
                trailing: TintaDropdown<Pages>(
                  value: settings.startPage,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w500,
                    color: AppColors.of(context).text,
                  ),
                  items: const [Pages.home, Pages.grades, Pages.timetable]
                      .map((p) => DropdownMenuItem<Pages>(
                            value: p,
                            child: Text(SettingsHelper.localizedPageTitles()[p]!
                                .capital()),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    _haptic();
                    settings.update(startPage: v);
                    setState(() {});
                  },
                ),
                borderRadius: const BorderRadius.all(Radius.circular(12.0)),
              ),
            ],
          ),
        ),
      ),

      // Language (dropdown)
      _SettingsSection(
        category: 'general',
        searchTerms: ['nyelv', 'language', 'Hungarian', 'English'],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              PanelButton(
                leading: Icon(Icons.language_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(alpha: .95)),
                title: Text('language'.i18n,
                    style: TextStyle(
                        color:
                            AppColors.of(context).text.withValues(alpha: .95))),
                trailing: TintaDropdown<String>(
                  value: settings.language,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w500,
                    color: AppColors.of(context).text,
                  ),
                  items: SettingsHelper.langMap.entries
                      .map((e) => DropdownMenuItem<String>(
                            value: e.key,
                            child: Text(e.value.trim()),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    _haptic();
                    Provider.of<SettingsProvider>(context, listen: false)
                        .update(language: v);
                    I18n.of(context).locale = Locale(v, v.toUpperCase());
                    if (Platform.isAndroid || Platform.isIOS) {
                      setupQuickActions();
                    }
                    setState(() {});
                  },
                ),
                borderRadius: const BorderRadius.all(Radius.circular(12.0)),
              ),
            ],
          ),
        ),
      ),

      // Vibration (dropdown)
      _SettingsSection(
        category: 'general',
        searchTerms: ['rezgés', 'vibrate', 'vibráció'],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              PanelButton(
                leading: Icon(Icons.vibration_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(alpha: .95)),
                title: Text('vibrate'.i18n,
                    style: TextStyle(
                        color:
                            AppColors.of(context).text.withValues(alpha: .95))),
                trailing: TintaDropdown<VibrationStrength>(
                  value: settings.vibrate,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w500,
                    color: AppColors.of(context).text,
                  ),
                  items: [
                    VibrationStrength.off,
                    VibrationStrength.light,
                    VibrationStrength.medium,
                    VibrationStrength.strong,
                  ]
                      .map((v) => DropdownMenuItem<VibrationStrength>(
                            value: v,
                            child: Text(
                                SettingsHelper.localizedVibrationTitles()[v] ??
                                    ''),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    settings.update(vibrate: v);
                    // play haptic with the newly selected strength
                    switch (v) {
                      case VibrationStrength.off:
                        break;
                      case VibrationStrength.light:
                        HapticFeedback.selectionClick();
                      case VibrationStrength.medium:
                        HapticFeedback.lightImpact();
                      case VibrationStrength.strong:
                        HapticFeedback.mediumImpact();
                    }
                    setState(() {});
                  },
                ),
                borderRadius: const BorderRadius.all(Radius.circular(12.0)),
              ),
            ],
          ),
        ),
      ),

      // ── APPEARANCE ───────────────────────────────────────────

      // Theme (dropdown)
      _SettingsSection(
        category: 'appearance',
        searchTerms: ['téma', 'theme', 'sötét', 'világos', 'dark', 'light'],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              PanelButton(
                leading: Icon(Icons.wb_sunny_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(alpha: .95)),
                title: Text('theme'.i18n,
                    style: TextStyle(
                        color:
                            AppColors.of(context).text.withValues(alpha: .95))),
                trailing: TintaDropdown<ThemeMode>(
                  value: settings.theme,
                  style: TextStyle(
                    fontSize: 14.0,
                    fontWeight: FontWeight.w500,
                    color: AppColors.of(context).text,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: ThemeMode.light,
                      child: Text('light'.i18n),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.dark,
                      child: Text('dark'.i18n),
                    ),
                    DropdownMenuItem(
                      value: ThemeMode.system,
                      child: Text('system'.i18n),
                    ),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    _haptic();
                    settings.update(theme: v);
                    Provider.of<ThemeModeObserver>(context, listen: false)
                        .changeTheme(v);
                    setState(() {});
                  },
                ),
                borderRadius: const BorderRadius.all(Radius.circular(12.0)),
              ),
            ],
          ),
        ),
      ),

      // Témaszín
      _SettingsSection(
        category: 'appearance',
        searchTerms: [
          'témaszín',
          'theme color',
          'szín',
          'color',
          'adaptív',
          'adaptive',
          'material you',
        ],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: _ThemeColorPicker(
            isOpen: _themeColorOpen,
            onToggle: () => setState(() => _themeColorOpen = !_themeColorOpen),
            selectedAccent: settings.accentColor,
            selectedColor: settings.adaptiveSeedColor,
            onTintaSelected: (accent) {
              _haptic();
              settings.update(accentColor: accent, adaptiveSeedColor: 0);
              Provider.of<ThemeModeObserver>(context, listen: false)
                  .changeTheme(settings.theme, updateNavbarColor: false);
              setState(() {});
            },
            onColorSelected: (color) {
              _haptic();
              // Material You colors only apply in adaptive mode.
              settings.update(
                  accentColor: AccentColor.adaptive,
                  adaptiveSeedColor: color?.value ?? 0);
              Provider.of<ThemeModeObserver>(context, listen: false)
                  .changeTheme(settings.theme, updateNavbarColor: false);
              setState(() {});
            },
          ),
        ),
      ),

      // Own colours + grade colours: the editors were in the code, but
      // nothing opened them (1.9)
      _SettingsSection(
        category: 'appearance',
        searchTerms: [
          'saját téma',
          'egyéni színek',
          'háttér',
          'jegyszínek',
          'jegy színe',
          'own theme',
          'custom colors',
          'grade colors',
          'eigenes design',
          'notenfarben',
        ],
        widget: SplittedPanel(
          padding: const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
          cardPadding: const EdgeInsets.all(4.0),
          children: [
            PanelButton(
              leading: Icon(Icons.palette_outlined,
                  size: 22.0,
                  color: AppColors.of(context).text.withValues(alpha: 0.95)),
              title: _titleWithSub(context, "own_theme".themeI18n,
                  "own_theme_sub".themeI18n),
              onPressed: () => SettingsHelper.accentColor(context),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12.0), bottom: Radius.circular(4.0)),
            ),
            PanelButton(
              leading: Icon(Icons.looks_5_outlined,
                  size: 22.0,
                  color: AppColors.of(context).text.withValues(alpha: 0.95)),
              title: _titleWithSub(context, "grade_colors".themeI18n,
                  "grade_colors_sub".themeI18n),
              onPressed: () => SettingsHelper.gradeColors(context),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4.0), bottom: Radius.circular(12.0)),
            ),
          ],
        ),
      ),

      // Theme sharing as a text code, no server (1.9)
      _SettingsSection(
        category: 'appearance',
        searchTerms: [
          'téma megosztása',
          'témakód',
          'kód',
          'megosztás',
          'share theme',
          'theme code',
          'design teilen',
        ],
        widget: SplittedPanel(
          padding: const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
          cardPadding: const EdgeInsets.all(4.0),
          children: [
            Builder(
              builder: (btnContext) => PanelButton(
                leading: Icon(AdaptiveIcons.share,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(alpha: 0.95)),
                title: _titleWithSub(context, "theme_share".themeI18n,
                    "theme_share_sub".themeI18n),
                onPressed: () => shareThemeCode(btnContext),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12.0), bottom: Radius.circular(4.0)),
              ),
            ),
            PanelButton(
              leading: Icon(Icons.content_paste_rounded,
                  size: 22.0,
                  color: AppColors.of(context).text.withValues(alpha: 0.95)),
              title: _titleWithSub(context, "theme_paste".themeI18n,
                  "theme_paste_sub".themeI18n),
              onPressed: () async {
                await pasteThemeCode(context);
                if (mounted) setState(() {});
              },
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4.0), bottom: Radius.circular(12.0)),
            ),
          ],
        ),
      ),

      // Glass effect with any theme (Üveg has it always) (1.9)
      _SettingsSection(
        category: 'appearance',
        searchTerms: [
          'üveg',
          'üveghatás',
          'áttetsző',
          'glass',
          'liquid glass',
          'glas',
        ],
        widget: Builder(builder: (context) {
          final isUveg = settings.accentColor == AccentColor.uveg;
          final on = settings.glassOn;
          void toggle(bool v) {
            _haptic();
            settings.update(glassEffect: v);
            setState(() {});
          }

          return SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                onPressed: isUveg ? null : () => toggle(!settings.glassEffect),
                title: DefaultTextStyle.merge(
                  style: TextStyle(
                      color: AppColors.of(context)
                          .text
                          .withValues(alpha: on ? .95 : .25)),
                  child: _titleWithSub(
                      context,
                      "glass_effect".i18n,
                      isUveg
                          ? "glass_effect_uveg".i18n
                          : "glass_effect_sub".i18n),
                ),
                leading: Icon(Icons.blur_on_rounded,
                    size: 22.0,
                    color: AppColors.of(context)
                        .text
                        .withValues(alpha: on ? .95 : .25)),
                trailing: TintaSwitch(
                  onChanged: isUveg ? null : toggle,
                  value: on,
                  activeColor: Theme.of(context).colorScheme.secondary,
                ),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12.0), bottom: Radius.circular(12.0)),
              ),
            ],
          );
        }),
      ),

      // Shadow effect
      _SettingsSection(
        category: 'appearance',
        searchTerms: ['árnyék', 'shadow', 'effect'],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                onPressed: () {
                  _haptic();
                  settings.update(shadowEffect: !settings.shadowEffect);
                  setState(() {});
                },
                title: Text("shadow_effect".i18n,
                    style: TextStyle(
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.shadowEffect ? .95 : .25))),
                leading: Icon(Icons.nightlight_round,
                    size: 22.0,
                    color: AppColors.of(context)
                        .text
                        .withValues(alpha: settings.shadowEffect ? .95 : .25)),
                trailing: TintaSwitch(
                  onChanged: (v) {
                    _haptic();
                    settings.update(shadowEffect: v);
                    setState(() {});
                  },
                  value: settings.shadowEffect,
                  activeColor: Theme.of(context).colorScheme.secondary,
                ),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12.0), bottom: Radius.circular(12.0)),
              ),
            ],
          ),
        ),
      ),

      // Appikon: automatikus (ünnepi + szülinapi) vagy fix (egyelőre csak Androidon)
      if (AppIconService.supported)
        _SettingsSection(
          category: 'appearance',
          searchTerms: [
            'ikon',
            'appikon',
            'ünnep',
            'karácsony',
            'szülinap',
            'icon'
          ],
          widget: Padding(
            padding: EdgeInsets.zero,
            child: SplittedPanel(
              padding:
                  const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
              cardPadding: const EdgeInsets.all(4.0),
              isSeparated: false,
              children: [
                PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 14.0),
                  onPressed: _pickAppIcon,
                  title: Text(appIconTitle(),
                      style: TextStyle(
                          color: AppColors.of(context)
                              .text
                              .withValues(alpha: .95))),
                  leading: Icon(Icons.celebration_rounded,
                      size: 22.0,
                      color: AppColors.of(context).text.withValues(alpha: .95)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(appIconLabel(_appIcon),
                          style: TextStyle(
                              fontSize: 14,
                              color: AppColors.of(context)
                                  .text
                                  .withValues(alpha: .6))),
                      const SizedBox(width: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: AppIconPreview(_appIcon, size: 30),
                      ),
                    ],
                  ),
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12.0),
                      bottom: Radius.circular(12.0)),
                ),
              ],
            ),
          ),
        ),

      // Navbar order
      _SettingsSection(
        category: 'appearance',
        searchTerms: [
          'navbar',
          'navigáció',
          'navigation',
          'átrendezés',
          'reorder',
          'menü',
          'menu',
        ],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              MenuNavbarOrder(
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12.0), bottom: Radius.circular(4.0)),
              ),
              const MenuMoreTiles(
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(4.0), bottom: Radius.circular(12.0)),
              ),
            ],
          ),
        ),
      ),

      // Rename subjects + teachers
      _SettingsSection(
        category: 'appearance',
        searchTerms: [
          'átnevezés',
          'rename',
          'tantárgy',
          'subject',
          'tanár',
          'teacher',
          'köszöntés',
          'köszönés',
          'welcome'
        ],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 14.0),
                onPressed: () => _showRenamePickerPopup(),
                title: Text("rename_both".i18n),
                leading: Icon(Icons.school_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(alpha: .95)),
                trailing: Icon(Icons.chevron_right_rounded,
                    color: AppColors.of(context).text.withValues(alpha: .55)),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12.0), bottom: Radius.circular(4.0)),
              ),
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 14.0),
                onPressed: _editWelcome,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("welcome_title".i18n),
                    Text(
                      settings.welcomeMessage.trim().isEmpty
                          ? "welcome_auto".i18n
                          : welcomeFromPattern(settings.welcomeMessage,
                              placeholder: "welcome_placeholder".i18n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 12.0,
                          color:
                              AppColors.of(context).text.withValues(alpha: .5)),
                    ),
                  ],
                ),
                leading: Icon(Icons.waving_hand_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(alpha: .95)),
                trailing: Icon(Icons.chevron_right_rounded,
                    color: AppColors.of(context).text.withValues(alpha: .55)),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4.0), bottom: Radius.circular(12.0)),
              ),
            ],
          ),
        ),
      ),

      // Timetable -> phone calendar
      _SettingsSection(
        category: 'general',
        searchTerms: ['naptár', 'calendar', 'órarend', 'timetable', 'szinkron'],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                onPressed: () => _setCalendarSync(!settings.calendarSync),
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "cal_title".i18n,
                      style: TextStyle(
                          color: AppColors.of(context).text.withValues(
                              alpha: settings.calendarSync ? .95 : .25)),
                    ),
                    Text(
                      settings.calendarSync
                          ? "cal_on_sub".i18n
                          : "cal_off_sub".i18n,
                      style: TextStyle(
                          fontSize: 12.0,
                          color:
                              AppColors.of(context).text.withValues(alpha: .5)),
                    ),
                  ],
                ),
                leading: Icon(
                  Icons.event_rounded,
                  size: 22.0,
                  color: AppColors.of(context)
                      .text
                      .withValues(alpha: settings.calendarSync ? .95 : .25),
                ),
                trailing: TintaSwitch(
                  onChanged: _setCalendarSync,
                  value: settings.calendarSync,
                  activeColor: Theme.of(context).colorScheme.secondary,
                ),
                borderRadius: const BorderRadius.all(Radius.circular(12.0)),
              ),
            ],
          ),
        ),
      ),

      // Live activity color (iOS only)
      if (Platform.isIOS)
        _SettingsSection(
          category: 'appearance',
          searchTerms: ['live activity', 'szín', 'color'],
          widget: Padding(
            padding: EdgeInsets.zero,
            child: SplittedPanel(
              padding:
                  const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
              cardPadding: const EdgeInsets.all(4.0),
              isSeparated: true,
              children: [
                PanelButton(
                  onPressed: () {
                    SettingsHelper.liveActivityColor(context);
                    setState(() {});
                  },
                  title: Text("live_activity_color".i18n,
                      style: TextStyle(
                          color: AppColors.of(context)
                              .text
                              .withValues(alpha: .95))),
                  leading: Icon(Icons.show_chart_rounded,
                      size: 22.0,
                      color: AppColors.of(context).text.withValues(alpha: .95)),
                  trailing: Container(
                    margin: const EdgeInsets.only(left: 2.0),
                    width: 12.0,
                    height: 12.0,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: settings.liveActivityColor),
                  ),
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(12.0),
                      bottom: Radius.circular(12.0)),
                ),
              ],
            ),
          ),
        ),

      // ── GRADES ───────────────────────────────────────────────

      // Rounding + Graph class average
      _SettingsSection(
        category: 'grades',
        searchTerms: [
          'kerekítés',
          'rounding',
          'átlag',
          'osztályátlag',
          'mentés',
          'export',
          'excel',
          'csv',
          'backup',
          'speichern',
          'ösztöndíj',
          'scholarship',
          'stipendium',
          'grafikon',
          'graph',
          'class avg'
        ],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              const MenuRounding(),
              Builder(builder: (context) {
                // No official and no DKT class average: nothing to draw, so
                // the switch is greyed out and says why.
                final gp = Provider.of<GradeProvider>(context);
                final official = gp.groupAverages.isNotEmpty;
                final available = official ||
                    gp.dktAverages.any((a) => a.classAverage != null);
                final on = settings.graphClassAvg && available;
                return PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                  onPressed: available
                      ? () {
                          settings.update(
                              graphClassAvg: !settings.graphClassAvg);
                          setState(() {});
                        }
                      : null,
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("graph_class_avg".i18n,
                          style: TextStyle(
                              color: AppColors.of(context)
                                  .text
                                  .withValues(alpha: on ? .95 : .25))),
                      // No official class average: say whether there is
                      // a line anyway.
                      if (!official)
                        Text(
                            (available
                                    ? "graph_class_avg_backup"
                                    : "graph_class_avg_none")
                                .i18n,
                            style: TextStyle(
                                fontSize: 12.5,
                                color: AppColors.of(context)
                                    .text
                                    .withValues(alpha: .45))),
                    ],
                  ),
                  leading: Icon(Icons.bar_chart_rounded,
                      size: 22.0,
                      color: AppColors.of(context)
                          .text
                          .withValues(alpha: on ? .95 : .25)),
                  trailing: Opacity(
                    opacity: available ? 1 : 0.4,
                    child: TintaSwitch(
                      onChanged: available
                          ? (v) {
                              _haptic();
                              settings.update(graphClassAvg: v);
                            }
                          : null,
                      value: on,
                      activeColor: Theme.of(context).colorScheme.secondary,
                    ),
                  ),
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(4.0), bottom: Radius.circular(4.0)),
                );
              }),
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                onPressed: () {
                  _haptic();
                  settings.update(showScholarship: !settings.showScholarship);
                  setState(() {});
                },
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("show_scholarship".i18n,
                        style: TextStyle(
                            color: AppColors.of(context).text.withValues(
                                alpha: settings.showScholarship ? .95 : .25))),
                    Text(
                      "show_scholarship_sub".i18n,
                      style: TextStyle(
                          fontSize: 12.0,
                          color:
                              AppColors.of(context).text.withValues(alpha: .5)),
                    ),
                  ],
                ),
                leading: Icon(Icons.savings_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(
                        alpha: settings.showScholarship ? .95 : .25)),
                trailing: TintaSwitch(
                  onChanged: (v) {
                    _haptic();
                    settings.update(showScholarship: v);
                    setState(() {});
                  },
                  value: settings.showScholarship,
                  activeColor: Theme.of(context).colorScheme.secondary,
                ),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4.0), bottom: Radius.circular(4.0)),
              ),
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                onPressed: () {
                  _haptic();
                  settings.update(showDktProgress: !settings.showDktProgress);
                  setState(() {});
                },
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("show_dkt_progress".i18n,
                        style: TextStyle(
                            color: AppColors.of(context).text.withValues(
                                alpha: settings.showDktProgress ? .95 : .25))),
                    Text(
                      "show_dkt_progress_sub".i18n,
                      style: TextStyle(
                          fontSize: 12.0,
                          color:
                              AppColors.of(context).text.withValues(alpha: .5)),
                    ),
                  ],
                ),
                leading: Icon(Icons.emoji_events_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(
                        alpha: settings.showDktProgress ? .95 : .25)),
                trailing: TintaSwitch(
                  onChanged: (v) {
                    _haptic();
                    settings.update(showDktProgress: v);
                    setState(() {});
                  },
                  value: settings.showDktProgress,
                  activeColor: Theme.of(context).colorScheme.secondary,
                ),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4.0), bottom: Radius.circular(4.0)),
              ),
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 14.0),
                onPressed: _exportGrades,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("export_grades".i18n),
                    Text(
                      "export_grades_sub".i18n,
                      style: TextStyle(
                          fontSize: 12.0,
                          color:
                              AppColors.of(context).text.withValues(alpha: .5)),
                    ),
                  ],
                ),
                leading: Icon(Icons.file_download_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(alpha: .95)),
                trailing: Icon(Icons.ios_share_rounded,
                    size: 20.0,
                    color: AppColors.of(context).text.withValues(alpha: .55)),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4.0), bottom: Radius.circular(12.0)),
              ),
            ],
          ),
        ),
      ),

      // Surprise grades + Good student
      _SettingsSection(
        category: 'grades',
        searchTerms: [
          'meglepetés',
          'surprise',
          'jegy',
          'grade',
          'ritkaság',
          'jó tanuló',
          'goodstudent',
          'good student'
        ],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                onPressed: () async {
                  SettingsHelper.surpriseGradeRarityText(
                    context,
                    title: 'rarity_title'.i18n,
                    cancel: 'cancel'.i18n,
                    done: 'done'.i18n,
                    rarities: [
                      "common".i18n,
                      "uncommon".i18n,
                      "rare".i18n,
                      "epic".i18n,
                      "legendary".i18n,
                    ],
                  );
                  setState(() {});
                },
                trailingDivider: true,
                title: Text("surprise_grades".i18n,
                    style: TextStyle(
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.gradeOpeningFun ? .95 : .25))),
                leading: Icon(Icons.card_giftcard_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(
                        alpha: settings.gradeOpeningFun ? .95 : .25)),
                trailing: TintaSwitch(
                  onChanged: (v) async {
                    _haptic();
                    settings.update(gradeOpeningFun: v);
                    setState(() {});
                  },
                  value: settings.gradeOpeningFun,
                  activeColor: Theme.of(context).colorScheme.secondary,
                ),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12.0), bottom: Radius.circular(4.0)),
              ),
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                onPressed: () async {
                  if (!settings.goodStudent) {
                    if (await showTintaConfirm(
                      context,
                      title: "attention".i18n,
                      message: "goodstudent_disclaimer".i18n,
                      confirmLabel: "understand".i18n,
                      barrierDismissible: false,
                      fallback: (context) => WillPopScope(
                        onWillPop: () async => false,
                        child: AlertDialog(
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.0)),
                          title: Text("attention".i18n),
                          content: Text("goodstudent_disclaimer".i18n),
                          actions: [
                            ActionButton(
                              label: "understand".i18n,
                              onTap: () => Navigator.of(context).pop(true),
                            ),
                          ],
                        ),
                      ),
                    )) {
                      if (!mounted) return;
                      settings.update(goodStudent: true);
                      Provider.of<GradeProvider>(context, listen: false)
                          .convertBySettings();
                      setState(() {});
                    }
                  } else {
                    settings.update(goodStudent: false);
                    Provider.of<GradeProvider>(context, listen: false)
                        .convertBySettings();
                    setState(() {});
                  }
                },
                title: Text("goodstudent".i18n,
                    style: TextStyle(
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.goodStudent ? .95 : .25))),
                leading: Icon(Icons.how_to_reg_rounded,
                    size: 22.0,
                    color: AppColors.of(context)
                        .text
                        .withValues(alpha: settings.goodStudent ? .95 : .25)),
                trailing: TintaSwitch(
                  onChanged: (v) async {
                    if (v) {
                      if (await showTintaConfirm(
                        context,
                        title: "attention".i18n,
                        message: "goodstudent_disclaimer".i18n,
                        confirmLabel: "understand".i18n,
                        barrierDismissible: false,
                        fallback: (context) => WillPopScope(
                          onWillPop: () async => false,
                          child: AlertDialog(
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.0)),
                            title: Text("attention".i18n),
                            content: Text("goodstudent_disclaimer".i18n),
                            actions: [
                              ActionButton(
                                label: "understand".i18n,
                                onTap: () => Navigator.of(context).pop(true),
                              ),
                            ],
                          ),
                        ),
                      )) {
                        if (!mounted) return;
                        settings.update(goodStudent: true);
                        Provider.of<GradeProvider>(context, listen: false)
                            .convertBySettings();
                        setState(() {});
                      }
                    } else {
                      settings.update(goodStudent: false);
                      Provider.of<GradeProvider>(context, listen: false)
                          .convertBySettings();
                      setState(() {});
                    }
                  },
                  value: settings.goodStudent,
                  activeColor: Theme.of(context).colorScheme.secondary,
                ),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4.0), bottom: Radius.circular(12.0)),
              ),
            ],
          ),
        ),
      ),

      // ── OTHER ────────────────────────────────────────────────

      // WearOS sync (Android only)
      if (Platform.isAndroid)
        _SettingsSection(
          category: 'other',
          searchTerms: [
            'wear',
            'wearos',
            'óra',
            'watch',
            'okosóra',
            'szinkronizáció',
            'sync',
            'párosítás',
            'pairing',
          ],
          widget: _buildWearSection(context),
        ),

      // Presentation mode
      _SettingsSection(
        category: 'other',
        searchTerms: [
          'bemutató',
          'presentation',
          'privacy',
          'adatok elrejtése'
        ],
        widget: Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: true,
            children: [
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                onPressed: () async {
                  _haptic();
                  settings.update(presentationMode: !settings.presentationMode);
                  setState(() {});
                },
                title: Text("presentation".i18n,
                    style: TextStyle(
                        color: AppColors.of(context).text.withValues(
                            alpha: settings.presentationMode ? .95 : .25))),
                leading: Icon(Icons.tv_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(
                        alpha: settings.presentationMode ? .95 : .25)),
                trailing: TintaSwitch(
                  onChanged: (v) async {
                    _haptic();
                    settings.update(presentationMode: v);
                    setState(() {});
                  },
                  value: settings.presentationMode,
                  activeColor: Theme.of(context).colorScheme.secondary,
                ),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12.0), bottom: Radius.circular(12.0)),
              ),
            ],
          ),
        ),
      ),

      // Backup: settings + profile picture to a file and back (1.9)
      _SettingsSection(
        category: 'other',
        searchTerms: [
          'mentés',
          'biztonsági mentés',
          'visszatöltés',
          'visszaállítás',
          'profilkép',
          'backup',
          'restore',
          'sicherung',
          'automatikus mentés',
          'auto backup',
        ],
        widget: SplittedPanel(
          padding: const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
          cardPadding: const EdgeInsets.all(4.0),
          children: [
            if (AutoBackup.isIos || AutoBackup.isAndroid)
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                leading: Icon(Icons.cloud_off_rounded,
                    size: 22.0,
                    color: AppColors.of(context)
                        .text
                        .withValues(alpha: settings.autoBackup ? .95 : .25)),
                title: _titleWithSub(
                    context,
                    "auto_backup".backupI18n,
                    AutoBackup.isIos
                        ? "auto_backup_sub_ios".backupI18n
                        : "auto_backup_sub_android".backupI18n),
                onPressed: () {
                  _haptic();
                  setAutoBackup(context, !settings.autoBackup)
                      .then((_) => mounted ? setState(() {}) : null);
                },
                trailing: TintaSwitch(
                  value: settings.autoBackup,
                  onChanged: (v) {
                    _haptic();
                    setAutoBackup(context, v)
                        .then((_) => mounted ? setState(() {}) : null);
                  },
                  activeColor: Theme.of(context).colorScheme.secondary,
                ),
                borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12.0), bottom: Radius.circular(4.0)),
              ),
            Builder(
              builder: (btnContext) => PanelButton(
                leading: Icon(Icons.save_alt_rounded,
                    size: 22.0,
                    color: AppColors.of(context).text.withValues(alpha: 0.95)),
                title: _titleWithSub(context, "backup_save".backupI18n,
                    "backup_save_sub".backupI18n),
                onPressed: () => saveBackupToFile(btnContext),
                borderRadius: BorderRadius.vertical(
                    top: Radius.circular(
                        AutoBackup.isIos || AutoBackup.isAndroid ? 4.0 : 12.0),
                    bottom: const Radius.circular(4.0)),
              ),
            ),
            PanelButton(
              leading: Icon(Icons.settings_backup_restore_rounded,
                  size: 22.0,
                  color: AppColors.of(context).text.withValues(alpha: 0.95)),
              title: _titleWithSub(context, "backup_restore".backupI18n,
                  "backup_restore_sub".backupI18n),
              onPressed: () => restoreBackupFromFile(context),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4.0), bottom: Radius.circular(12.0)),
            ),
          ],
        ),
      ),

      // (Analytics toggle removed: Tinta sends no analytics.)

      // About
      _SettingsSection(
        category: 'about',
        searchTerms: [
          'hiba',
          'hibabejelentés',
          'bug',
          'adatvédelem',
          'privacy',
          'github',
          'weboldal',
          'website',
          'licenc',
          'license',
          'névjegy',
          'about',
          'ismerkedés',
          'bemutató',
          'tour',
          'einführung'
        ],
        widget: SplittedPanel(
          padding: const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
          cardPadding: const EdgeInsets.all(4.0),
          children: [
            PanelButton(
              leading: Icon(Icons.auto_stories_rounded,
                  size: 22.0,
                  color: AppColors.of(context).text.withValues(alpha: 0.95)),
              title: _titleWithSub(context, "onboarding_again".obI18n,
                  "onboarding_again_sub".obI18n),
              onPressed: () {
                // Back to the main screens, the tour runs on top of them.
                Navigator.of(context, rootNavigator: true)
                    .popUntil((r) => r.isFirst);
                LiveTour.start();
              },
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(12.0), bottom: Radius.circular(4.0)),
            ),
            PanelButton(
              leading: Icon(Icons.bug_report_rounded,
                  size: 22.0,
                  color: AppColors.of(context).text.withValues(alpha: 0.95)),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("bug_report".i18n),
                  Text("bug_report_sub".i18n,
                      style: TextStyle(
                          fontSize: 12.0,
                          color: AppColors.of(context)
                              .text
                              .withValues(alpha: .5))),
                ],
              ),
              onPressed: () => shareBugReport(),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4.0), bottom: Radius.circular(4.0)),
            ),
            PanelButton(
              leading: Icon(Icons.lock_rounded,
                  size: 22.0,
                  color: AppColors.of(context).text.withValues(alpha: 0.95)),
              title: Text("privacy".i18n),
              onPressed: () => _openPrivacy(context),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4.0), bottom: Radius.circular(4.0)),
            ),
            PanelButton(
              leading: Icon(Icons.language_rounded,
                  size: 22.0,
                  color: AppColors.of(context).text.withValues(alpha: 0.95)),
              title: Text("website".i18n),
              onPressed: () => launchUrl(Uri.parse("https://tinta.pacuka.hu"),
                  mode: LaunchMode.externalApplication),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4.0), bottom: Radius.circular(4.0)),
            ),
            PanelButton(
              leading: Icon(Icons.code_rounded,
                  size: 22.0,
                  color: AppColors.of(context).text.withValues(alpha: 0.95)),
              title: const Text("GitHub"),
              onPressed: () => launchUrl(
                  Uri.parse("https://github.com/Pacuka/tinta"),
                  mode: LaunchMode.externalApplication),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4.0), bottom: Radius.circular(4.0)),
            ),
            PanelButton(
              leading: Icon(Icons.emoji_events_rounded,
                  size: 22.0,
                  color: AppColors.of(context).text.withValues(alpha: 0.95)),
              title: Text("licenses".i18n),
              onPressed: () => showLicensePage(
                  context: context,
                  applicationName: "Tinta",
                  applicationLegalese: "packagetext".i18n),
              borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4.0), bottom: Radius.circular(12.0)),
            ),
          ],
        ),
      ),
    ];
  }

  void _openPrivacy(BuildContext context) => PrivacyView.show(context);

  Widget _titleWithSub(BuildContext context, String title, String sub) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(title),
          Text(sub,
              style: TextStyle(
                  fontSize: 12.0,
                  color: AppColors.of(context).text.withValues(alpha: .5))),
        ],
      );

  // ── WearOS sync section ──────────────────────────────────────────────────

  Widget _buildWearSection(BuildContext context) {
    return Consumer<WearProvider>(
      builder: (context, wear, _) {
        final connected = wear.watchConnected;
        final syncEnabled = wear.syncEnabled;
        final lastSync = wear.lastSync;
        final pendingCode = wear.pendingPairCode;

        // Auto-show pairing modal when a new request arrives (guard: only once per code)
        if (pendingCode != null && pendingCode != _lastShownPairingCode) {
          _lastShownPairingCode = pendingCode;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) _showPairingDialog(context, wear, pendingCode);
          });
        }

        String lastSyncText = 'Még nem szinkronizált';
        if (lastSync != null) {
          final diff = DateTime.now().difference(lastSync);
          if (diff.inMinutes < 1) {
            lastSyncText = 'Most szinkronizált';
          } else if (diff.inHours < 1) {
            lastSyncText = '${diff.inMinutes} perce';
          } else if (diff.inDays < 1) {
            lastSyncText = '${diff.inHours} órája';
          } else {
            lastSyncText = '${diff.inDays} napja';
          }
        }

        return Padding(
          padding: EdgeInsets.zero,
          child: SplittedPanel(
            padding:
                const EdgeInsets.only(bottom: 14.0, left: 24.0, right: 24.0),
            cardPadding: const EdgeInsets.all(4.0),
            isSeparated: false,
            children: [
              // ── Pairing request banner ──────────────────────────────
              if (pendingCode != null)
                PanelButton(
                  padding: const EdgeInsets.only(left: 14.0, right: 14.0),
                  onPressed: () =>
                      _showPairingDialog(context, wear, pendingCode),
                  title: const Text(
                    'WearOS app találva — Csatlakoztatás',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  leading: const Icon(Icons.watch_rounded,
                      size: 22.0, color: Colors.green),
                  trailing: const Icon(Icons.arrow_forward_rounded,
                      size: 18.0, color: Colors.green),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12.0),
                    bottom: Radius.circular(4.0),
                  ),
                ),
              // ── Sync toggle ─────────────────────────────────────────
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 6.0),
                onPressed: () {
                  _haptic();
                  wear.setSyncEnabled(!syncEnabled);
                },
                title: Text(
                  'WearOS szinkronizáció',
                  style: TextStyle(
                    color: AppColors.of(context)
                        .text
                        .withValues(alpha: syncEnabled ? .95 : .25),
                  ),
                ),
                leading: Icon(
                  Icons.watch_rounded,
                  size: 22.0,
                  color: AppColors.of(context)
                      .text
                      .withValues(alpha: syncEnabled ? .95 : .25),
                ),
                trailingDivider: true,
                trailing: TintaSwitch(
                  onChanged: (v) {
                    _haptic();
                    wear.setSyncEnabled(v);
                  },
                  value: syncEnabled,
                  activeColor: Theme.of(context).colorScheme.secondary,
                ),
                borderRadius: BorderRadius.vertical(
                  top: pendingCode != null
                      ? Radius.zero
                      : const Radius.circular(12.0),
                  bottom: const Radius.circular(4.0),
                ),
              ),
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 14.0),
                onPressed: () async {
                  _haptic();
                  await wear.refreshConnection();
                  setState(() {});
                },
                title: Text(
                  connected ? 'Óra csatlakoztatva' : 'Nincs csatlakoztatva',
                  style: TextStyle(
                    color: AppColors.of(context).text.withValues(alpha: .85),
                  ),
                ),
                leading: Icon(
                  connected ? Icons.watch_rounded : Icons.watch_off_rounded,
                  size: 22.0,
                  color: connected
                      ? Colors.green
                      : AppColors.of(context).text.withValues(alpha: .35),
                ),
                trailing: Text(
                  connected ? 'Aktív' : 'Nincs',
                  style: TextStyle(
                    fontSize: 13.0,
                    color: connected
                        ? Colors.green
                        : AppColors.of(context).text.withValues(alpha: .35),
                  ),
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4.0),
                  bottom: Radius.circular(4.0),
                ),
              ),
              if (connected && wear.watchVersion != null)
                _buildWatchAppRow(context, wear),
              PanelButton(
                padding: const EdgeInsets.only(left: 14.0, right: 14.0),
                onPressed: syncEnabled
                    ? () async {
                        _haptic();
                        await wear.forceSyncToWatch(context);
                        setState(() {});
                      }
                    : null,
                title: Text(
                  'Manuális szinkronizálás',
                  style: TextStyle(
                    color: AppColors.of(context)
                        .text
                        .withValues(alpha: syncEnabled ? .85 : .35),
                  ),
                ),
                leading: Icon(
                  Icons.sync_rounded,
                  size: 22.0,
                  color: AppColors.of(context)
                      .text
                      .withValues(alpha: syncEnabled ? .85 : .35),
                ),
                trailing: Text(
                  lastSyncText,
                  style: TextStyle(
                    fontSize: 12.0,
                    color: AppColors.of(context).text.withValues(alpha: .4),
                  ),
                ),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(4.0),
                  bottom: Radius.circular(12.0),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// The watch app's version, and its update from the phone when a newer
  /// release has a watch installer.
  Widget _buildWatchAppRow(BuildContext context, WearProvider wear) {
    final release = pickWearUpdate(updateProvider.releases, wear.watchVersion);
    final state = wear.updateState;
    final busy = state == WearUpdateState.downloading ||
        state == WearUpdateState.sending ||
        state == WearUpdateState.waitingForWatch;

    final String title;
    String status;
    switch (state) {
      case WearUpdateState.downloading:
        title = 'Óra-app letöltése';
        status = '${(wear.updateProgress * 100).round()}%';
      case WearUpdateState.sending:
        title = 'Átküldés az órára…';
        status = 'Pár percig tarthat';
      case WearUpdateState.waitingForWatch:
        title = 'Hagyd jóvá az órán';
        status = 'Nyisd meg a Tintát';
      case WearUpdateState.done:
        title = 'Az óra-app frissült';
        status = wear.watchVersion!;
      case WearUpdateState.failed:
        title = wear.updateError ?? 'Nem sikerült a frissítés';
        status = 'Újra';
      case WearUpdateState.idle:
        title = release != null ? 'Óra-app frissítése' : 'Óra-app';
        status = release != null
            ? '${wear.watchVersion} → ${release.version}'
            : wear.watchVersion!;
    }
    final canStart = release != null && !busy;

    return PanelButton(
      padding: const EdgeInsets.only(left: 14.0, right: 14.0),
      onPressed: canStart
          ? () {
              _haptic();
              wear.updateWatch(release);
            }
          : null,
      title: Text(
        title,
        style: TextStyle(
          color: AppColors.of(context).text.withValues(alpha: .85),
        ),
      ),
      leading: Icon(
        canStart ? Icons.system_update_rounded : Icons.info_outline_rounded,
        size: 22.0,
        color: canStart
            ? Theme.of(context).colorScheme.secondary
            : AppColors.of(context).text.withValues(alpha: .6),
      ),
      trailing: Text(
        status,
        style: TextStyle(
          fontSize: 12.0,
          color: canStart
              ? Theme.of(context).colorScheme.secondary
              : AppColors.of(context).text.withValues(alpha: .4),
        ),
      ),
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(4.0),
        bottom: Radius.circular(4.0),
      ),
    );
  }

  void _showPairingDialog(
      BuildContext context, WearProvider wear, String expectedCode) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _PairingDialog(wear: wear),
    ).then((_) {
      // Reset guard so a future pairing request can auto-show again
      _lastShownPairingCode = null;
    });
  }
}

// ── Inline Theme Color Picker ─────────────────────────────────────────────

class _ThemeColorPicker extends StatelessWidget {
  final bool isOpen;
  final VoidCallback onToggle;
  final AccentColor selectedAccent;
  final Color? selectedColor;
  final void Function(AccentColor) onTintaSelected;
  final void Function(Color?) onColorSelected;

  const _ThemeColorPicker({
    required this.isOpen,
    required this.onToggle,
    required this.selectedAccent,
    required this.selectedColor,
    required this.onTintaSelected,
    required this.onColorSelected,
  });

  static const Map<AccentColor, String> _tintaThemes = {
    AccentColor.kobalt: 'Kobalt',
    AccentColor.feketeSarga: 'Fekete-sárga',
    AccentColor.petrol: 'Petrol',
    AccentColor.uveg: 'Üveg',
  };

  // Colors in hue order (spectrum: red → pink)
  static const List<Color> _colors = [
    Color(0xFFEF5350), // red
    Color(0xFFFF7043), // deep orange
    Color(0xFFFFA726), // orange
    Color(0xFFFFCA28), // amber
    Color(0xFFD4E157), // lime
    Color(0xFF66BB6A), // green
    Color(0xFF26A69A), // teal
    Color(0xFF29B6F6), // light blue
    Color(0xFF42A5F5), // blue
    Color(0xFF5C6BC0), // indigo
    Color(0xFF7E57C2), // deep purple
    Color(0xFFAB47BC), // purple
    Color(0xFFEC407A), // pink
    Color(0xFF8D6E63), // brown
    Color(0xFF78909C), // blue grey
  ];

  @override
  Widget build(BuildContext context) {
    final textColor = AppColors.of(context).text;
    final accentColor = Theme.of(context).colorScheme.secondary;
    final isAdaptive = selectedAccent == AccentColor.adaptive;
    final isSystem = isAdaptive && selectedColor == null;

    return Padding(
      padding: const EdgeInsets.only(left: 24.0, right: 24.0, bottom: 14.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.0),
        child: Container(
          color: Theme.of(context).colorScheme.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(4.0),
                child: PanelButton(
                  onPressed: onToggle,
                  title: Text(
                    'material_you_color'.i18n,
                    style: TextStyle(color: textColor.withValues(alpha: .95)),
                  ),
                  leading: Icon(Icons.color_lens_rounded,
                      size: 22.0, color: textColor.withValues(alpha: .95)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 12.0,
                        height: 12.0,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                      const SizedBox(width: 6.0),
                      AnimatedRotation(
                        turns: isOpen ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(Icons.keyboard_arrow_down_rounded,
                            size: 20.0, color: textColor.withValues(alpha: .6)),
                      ),
                    ],
                  ),
                  borderRadius: BorderRadius.vertical(
                    top: const Radius.circular(12.0),
                    bottom: Radius.circular(isOpen ? 4.0 : 12.0),
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeInOut,
                child: isOpen
                    ? Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 12.0, horizontal: 8.0),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 4.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Tinta themes, with names
                              for (final t in _tintaThemes.entries) ...[
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _ColorDot(
                                      color: accentColorMap[t.key]!,
                                      isSelected: selectedAccent == t.key,
                                      isSystem: false,
                                      onTap: () => onTintaSelected(t.key),
                                      accentColor: accentColor,
                                    ),
                                    const SizedBox(height: 6.0),
                                    Text(
                                      t.value,
                                      style: TextStyle(
                                        fontSize: 11.0,
                                        color: textColor.withValues(alpha: .75),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 12.0),
                              ],
                              Container(
                                width: 1.5,
                                height: 32.0,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 4.0),
                                decoration: BoxDecoration(
                                  color: textColor.withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(1.0),
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              // System (Material You) option
                              _ColorDot(
                                color: Theme.of(context).colorScheme.primary,
                                isSelected: isSystem,
                                isSystem: true,
                                onTap: () => onColorSelected(null),
                                accentColor: accentColor,
                              ),
                              const SizedBox(width: 8.0),
                              // Divider
                              Container(
                                width: 1.5,
                                height: 32.0,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 4.0),
                                decoration: BoxDecoration(
                                  color: textColor.withValues(alpha: .15),
                                  borderRadius: BorderRadius.circular(1.0),
                                ),
                              ),
                              const SizedBox(width: 8.0),
                              // Color circles
                              for (final c in _colors) ...[
                                _ColorDot(
                                  color: c,
                                  isSelected: isAdaptive &&
                                      selectedColor != null &&
                                      selectedColor!.value == c.value,
                                  isSystem: false,
                                  onTap: () => onColorSelected(c),
                                  accentColor: accentColor,
                                ),
                                const SizedBox(width: 8.0),
                              ],
                            ],
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  final Color color;
  final bool isSelected;
  final bool isSystem;
  final VoidCallback onTap;
  final Color accentColor;

  const _ColorDot({
    required this.color,
    required this.isSelected,
    required this.isSystem,
    required this.onTap,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 36.0,
        height: 36.0,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border:
              isSelected ? Border.all(color: Colors.white, width: 2.5) : null,
        ),
        child: isSystem
            ? Icon(Icons.smartphone_rounded,
                size: 18.0,
                color: color.computeLuminance() > 0.4
                    ? Colors.black54
                    : Colors.white70)
            : isSelected
                ? Icon(Icons.check_rounded,
                    size: 18.0,
                    color: color.computeLuminance() > 0.5
                        ? Colors.black87
                        : Colors.white)
                : null,
      ),
    );
  }
}

// ── Pairing Dialog ────────────────────────────────────────────────────────────

class _PairingDialog extends StatefulWidget {
  final WearProvider wear;
  const _PairingDialog({required this.wear});

  @override
  State<_PairingDialog> createState() => _PairingDialogState();
}

class _PairingDialogState extends State<_PairingDialog> {
  final _codeController = TextEditingController();
  final _focusNode = FocusNode();
  bool _isError = false;

  @override
  void dispose() {
    _codeController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TintaAlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
      icon: const Icon(Icons.watch_rounded, size: 36.0, color: Colors.green),
      title: const Text(
        'WearOS app találva',
        textAlign: TextAlign.center,
        style: TextStyle(fontWeight: FontWeight.w700),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Add meg az órán megjelenő 6 jegyű kódot a párosításhoz.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13.5),
          ),
          const SizedBox(height: 16.0),
          TextField(
            controller: _codeController,
            focusNode: _focusNode,
            autofocus: true,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6,
            style: const TextStyle(
                fontSize: 24.0,
                fontWeight: FontWeight.w800,
                letterSpacing: 8.0),
            decoration: InputDecoration(
              hintText: '------',
              counterText: '',
              errorText: _isError ? 'Helytelen kód' : null,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12.0)),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            widget.wear.dismissPairingRequest();
            Navigator.pop(context);
          },
          child: const Text('Mégse'),
        ),
        FilledButton(
          onPressed: () async {
            final ok =
                await widget.wear.confirmPairing(_codeController.text.trim());
            if (ok) {
              if (mounted) Navigator.pop(context);
            } else {
              setState(() => _isError = true);
              _focusNode.requestFocus();
            }
          },
          child: const Text('Csatlakoztatás'),
        ),
      ],
    );
  }
}
