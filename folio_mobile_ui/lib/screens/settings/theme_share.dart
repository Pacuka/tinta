import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:folio/helpers/theme_code.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio/theme/observer.dart';
import 'package:folio_mobile_ui/common/custom_snack_bar.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import 'theme_share.i18n.dart';

/// Shares the current look as a text code (no server).
Future<void> shareThemeCode(BuildContext context) async {
  final settings = Provider.of<SettingsProvider>(context, listen: false);
  final box = context.findRenderObject() as RenderBox?;
  final code = ThemeCode.fromSettings(settings).encode();
  await SharePlus.instance.share(ShareParams(
    text: 'theme_share_text'.themeI18n.replaceFirst('%s', code),
    subject: 'theme_share_subject'.themeI18n,
    sharePositionOrigin:
        box == null ? null : box.localToGlobal(Offset.zero) & box.size,
  ));
}

/// Asks for a theme code (prefilled from the clipboard when it holds one)
/// and applies it.
Future<void> pasteThemeCode(BuildContext context) async {
  final settings = Provider.of<SettingsProvider>(context, listen: false);
  final clip = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? '';
  if (!context.mounted) return;
  final controller = TextEditingController(
      text: ThemeCode.tryParse(clip) != null ? clip.trim() : '');

  final text = await showDialog<String>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text('theme_paste_title'.themeI18n),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('theme_paste_hint'.themeI18n,
              style: TextStyle(
                  fontSize: 13,
                  color: AppColors.of(c).text.withValues(alpha: .6))),
          const SizedBox(height: 12),
          TextField(
            controller: controller,
            autofocus: controller.text.isEmpty,
            minLines: 1,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText: themeCodePrefix,
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text('cancel'.themeI18n)),
        FilledButton(
            onPressed: () => Navigator.pop(c, controller.text),
            child: Text('theme_paste_apply'.themeI18n)),
      ],
    ),
  );
  controller.dispose();
  if (text == null || !context.mounted) return;

  final theme = ThemeCode.tryParse(text);
  if (theme == null) {
    ScaffoldMessenger.of(context).showSnackBar(CustomSnackBar(
      context: context,
      content: Text('theme_code_bad'.themeI18n),
      backgroundColor: AppColors.of(context).red,
      duration: const Duration(seconds: 3),
    ));
    return;
  }
  await theme.apply(settings);
  if (!context.mounted) return;
  Provider.of<ThemeModeObserver>(context, listen: false)
      .changeTheme(settings.theme, updateNavbarColor: false);
  ScaffoldMessenger.of(context).showSnackBar(CustomSnackBar(
    context: context,
    content: Text('theme_code_ok'.themeI18n),
    duration: const Duration(seconds: 2),
  ));
}
