import 'package:flutter/material.dart';
import 'package:flutter_custom_tabs/flutter_custom_tabs.dart' as tabs;
import 'package:folio_kreta_api/client/client.dart';
import 'package:provider/provider.dart';

/// Opens the student DKT (Digitális Kollaborációs Tér), already logged in.
void openDKT(BuildContext context) {
  final kretaClient = Provider.of<KretaClient>(context, listen: false);
  tabs.launchUrl(
    Uri.parse(
        "https://dkttanulo.e-kreta.hu/sso?id_token=${kretaClient.idToken}"),
    customTabsOptions: tabs.CustomTabsOptions(
      showTitle: true,
      colorSchemes: tabs.CustomTabsColorSchemes(
        defaultPrams: tabs.CustomTabsColorSchemeParams(
          toolbarColor: Theme.of(context).scaffoldBackgroundColor,
        ),
      ),
    ),
  );
}
