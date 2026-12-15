import 'package:flutter/material.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart' as tabs;
import 'package:folio_kreta_api/client/client.dart';
import 'package:provider/provider.dart';

/// Opens the student DKT (Digitális Kollaborációs Tér), already logged in.
///
/// The id_token is only kept in memory and only set by a token refresh, so it
/// is usually missing (app started with a still valid access token) or
/// expired. Refresh first to get a fresh one; without it DKT falls back to the
/// KRÉTA login page, which fails inside some custom tab providers.
Future<void> openDKT(BuildContext context) async {
  final kretaClient = Provider.of<KretaClient>(context, listen: false);
  final toolbarColor = Theme.of(context).scaffoldBackgroundColor;

  await kretaClient.refreshLogin(force: true);
  final idToken = kretaClient.idToken;
  print("DEBUG: openDKT id_token ${idToken == null ? 'missing' : 'ok'}");

  final url = idToken != null
      ? "https://dkttanulo.e-kreta.hu/sso?id_token=$idToken"
      : "https://dkttanulo.e-kreta.hu/";

  await tabs.launchUrl(
    Uri.parse(url),
    customTabsOptions: tabs.CustomTabsOptions(
      showTitle: true,
      colorSchemes: tabs.CustomTabsColorSchemes(
        defaultPrams: tabs.CustomTabsColorSchemeParams(
          toolbarColor: toolbarColor,
        ),
      ),
    ),
  );
}
