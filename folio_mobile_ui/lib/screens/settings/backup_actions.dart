import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/helpers/auto_backup.dart';
import 'package:folio/helpers/settings_backup.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio/utils/app_restart.dart';
import 'package:folio_mobile_ui/common/custom_snack_bar.dart';
import 'package:folio_mobile_ui/common/tinta_confirm.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'backup_actions.i18n.dart';

String _two(int n) => n.toString().padLeft(2, '0');

/// "tinta-mentes-2026-12-15.json"
String backupFileName(DateTime d) =>
    'tinta-mentes-${d.year}-${_two(d.month)}-${_two(d.day)}.json';

/// Settings › Mentés fájlba: writes the backup and opens the share sheet
/// (Files / Drive / Discord…).
Future<void> saveBackupToFile(BuildContext context) async {
  final database = Provider.of<DatabaseProvider>(context, listen: false);
  final userId = Provider.of<UserProvider>(context, listen: false).id;
  final box = context.findRenderObject() as RenderBox?;
  try {
    final package = await PackageInfo.fromPlatform();
    final backup = await exportBackup(database,
        userId: userId, appVersion: package.version);
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${backupFileName(DateTime.now())}');
    await file.writeAsString(jsonEncode(backup));
    await SharePlus.instance.share(ShareParams(
      files: [XFile(file.path, mimeType: 'application/json')],
      subject: 'backup_share_subject'.backupI18n,
      sharePositionOrigin:
          box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    ));
  } catch (_) {
    if (context.mounted)
      _snack(context, 'backup_failed'.backupI18n, error: true);
  }
}

/// Settings › Visszatöltés fájlból: picks a backup, asks, writes it and
/// restarts the app so every screen picks the restored settings up.
Future<void> restoreBackupFromFile(BuildContext context) async {
  final res =
      await FilePicker.platform.pickFiles(type: FileType.any, withData: true);
  final bytes = res?.files.single.bytes;
  if (bytes == null || !context.mounted) return;

  Map<String, dynamic> backup;
  try {
    backup = parseBackup(utf8.decode(bytes));
  } catch (_) {
    _snack(context, 'backup_not_valid'.backupI18n, error: true);
    return;
  }

  final ok = await showTintaConfirm(
    context,
    title: 'restore_q_title'.backupI18n,
    message: 'restore_q'.backupI18n,
    confirmLabel: 'restore_confirm'.backupI18n,
    cancelLabel: 'cancel'.backupI18n,
    fallback: (c) => AlertDialog(
      title: Text('restore_q_title'.backupI18n),
      content: Text('restore_q'.backupI18n),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('cancel'.backupI18n)),
        FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('restore_confirm'.backupI18n)),
      ],
    ),
  );
  if (!ok || !context.mounted) return;
  await _apply(context, backup);
}

/// iPhone, first start after a reinstall: offers the automatic backup the
/// earlier install left in the Keychain. True when it was restored (the app
/// restarts).
Future<bool> offerAutoBackupRestore(BuildContext context,
    {VoidCallback? beforeRestore}) async {
  final backup = await AutoBackup.find();
  if (backup == null || !context.mounted) return false;
  final ok = await showTintaConfirm(
    context,
    title: 'auto_found_title'.backupI18n,
    message: 'auto_found_body'.backupI18n,
    confirmLabel: 'restore_confirm'.backupI18n,
    cancelLabel: 'auto_found_no'.backupI18n,
    fallback: (c) => AlertDialog(
      title: Text('auto_found_title'.backupI18n),
      content: Text('auto_found_body'.backupI18n),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text('auto_found_no'.backupI18n)),
        FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text('restore_confirm'.backupI18n)),
      ],
    ),
  );
  if (!ok || !context.mounted) return false;
  beforeRestore?.call();
  await _apply(context, backup);
  return true;
}

/// The automatic backup switch: on saves right away, off deletes the copy.
Future<void> setAutoBackup(BuildContext context, bool on) async {
  final settings = Provider.of<SettingsProvider>(context, listen: false);
  final database = Provider.of<DatabaseProvider>(context, listen: false);
  final userId = Provider.of<UserProvider>(context, listen: false).id;
  await settings.update(autoBackup: on);
  if (on) {
    await AutoBackup.save(database, settings, userId);
  } else {
    await AutoBackup.clear();
  }
}

Future<void> _apply(BuildContext context, Map<String, dynamic> backup) async {
  final database = Provider.of<DatabaseProvider>(context, listen: false);
  final userId = Provider.of<UserProvider>(context, listen: false).id;
  try {
    await importBackup(database, backup, userId: userId);
  } catch (_) {
    if (context.mounted)
      _snack(context, 'backup_failed'.backupI18n, error: true);
    return;
  }
  if (!context.mounted) return;
  // Back to the first screen, then rebuild everything from the database.
  final restart = AppRestart.restarter(context);
  Navigator.of(context, rootNavigator: true).popUntil((r) => r.isFirst);
  await restart();
}

void _snack(BuildContext context, String text, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(CustomSnackBar(
    context: context,
    content: Text(text),
    backgroundColor: error ? AppColors.of(context).red : null,
    duration: const Duration(seconds: 3),
  ));
}
