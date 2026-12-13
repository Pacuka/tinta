import 'dart:io';

import 'package:folio/models/settings.dart';
import 'package:folio_mobile_ui/common/tinta_dialog.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:flutter/material.dart';
import 'package:folio/models/news.dart';
import 'package:folio/utils/format.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart';
import 'package:flutter_linkify/flutter_linkify.dart';
import 'package:provider/provider.dart';
import 'package:folio_mobile_ui/screens/settings/settings_screen.i18n.dart';

class NewsView extends StatelessWidget {
  const NewsView(this.news, {super.key});

  final News news;

  void _open(BuildContext context, String url) => launchUrl(
        Uri.parse(url),
        customTabsOptions: CustomTabsOptions(
          showTitle: true,
          colorSchemes: CustomTabsColorSchemes(
            defaultPrams: CustomTabsColorSchemeParams(
                toolbarColor: Theme.of(context).scaffoldBackgroundColor),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.secondary;
    return TintaAlertDialog(
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(22.0))),
      icon: Icon(
        news.emergency ? Icons.priority_high_rounded : Icons.campaign_rounded,
        size: 32.0,
        color: news.emergency ? Colors.orange : accent,
      ),
      title: Text(
        news.title,
        textAlign: TextAlign.center,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 19.0),
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * .5),
        child: SingleChildScrollView(
          child: SelectableLinkify(
            // flutter_linkify passes a null builder through and that hides
            // the Copy menu; give SelectableText its usual one back.
            contextMenuBuilder: (context, state) =>
                AdaptiveTextSelectionToolbar.editableText(
                    editableTextState: state),
            text: news.content.escapeHtml(),
            options: const LinkifyOptions(removeWww: true),
            onOpen: (link) => _open(context, link.url),
            style: TextStyle(
                fontSize: 15.0,
                height: 1.4,
                color: AppColors.of(context).text.withValues(alpha: .85)),
            linkStyle: TextStyle(color: accent),
          ),
        ),
      ),
      actions: [
        if (news.link != "")
          TextButton(
            onPressed: () => _open(context, news.link),
            child: Text(
              news.openLabel != "" ? news.openLabel : "open".i18n,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: Text("done".i18n,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  static Future<T?> show<T>(News news,
      {required BuildContext context, bool force = false}) {
    if (news.title == "") return Future<T?>.value(null);

    bool popup = news.platform == 'all' || force;

    if (Provider.of<SettingsProvider>(context, listen: false).newsEnabled ||
        news.emergency ||
        force) {
      switch (news.platform.trim().toLowerCase()) {
        case "android":
          if (Platform.isAndroid) popup = true;
          break;
        case "ios":
          if (Platform.isIOS) popup = true;
          break;
        case "linux":
          if (Platform.isLinux) popup = true;
          break;
        case "windows":
          if (Platform.isWindows) popup = true;
          break;
        case "macos":
          if (Platform.isMacOS) popup = true;
          break;
        case "all":
          popup = true;
          break;
        default:
          popup = true;
      }
    } else {
      popup = false;
    }

    if (popup) {
      return showDialog<T?>(
          context: context,
          builder: (context) => NewsView(news),
          barrierDismissible: true);
    } else {
      return Future<T?>.value(null);
    }
  }
}
