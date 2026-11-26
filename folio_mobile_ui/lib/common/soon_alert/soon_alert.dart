import 'package:folio_mobile_ui/common/action_button.dart';
import 'package:folio_mobile_ui/common/soon_alert/soon_alert.i18n.dart';
import 'package:folio_mobile_ui/common/tinta_dialog.dart';
import 'package:folio_mobile_ui/common/tinta_confirm.dart';
import 'package:flutter/material.dart';

class SoonAlert extends StatelessWidget {
  const SoonAlert({super.key});

  // iPhone: Apple's own alert; Android: the same dialog as before.
  static show({required BuildContext context}) => showTintaConfirm(
        context,
        title: 'soon'.i18n,
        message: 'soon_body'.i18n,
        confirmLabel: "Ok",
        fallback: (context) => const SoonAlert(),
      );

  @override
  Widget build(BuildContext context) {
    return TintaAlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.0)),
      title: Text('soon'.i18n),
      content: Text('soon_body'.i18n),
      actions: [
        ActionButton(label: "Ok", onTap: () => Navigator.of(context).pop())
      ],
    );
  }
}
