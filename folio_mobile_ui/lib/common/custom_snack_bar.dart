import 'package:folio/theme/colors/colors.dart';
import 'package:flutter/material.dart';

// ignore: non_constant_identifier_names
SnackBar CustomSnackBar({
  required Widget content,
  required BuildContext context,
  Brightness? brightness,
  Color? backgroundColor,
  Duration? duration,
  String? actionLabel,
  VoidCallback? onAction,
}) {
  // backgroundColor > Brightness > current theme (follows the Tinta themes,
  // not Folio's fixed palette)
  final scheme = Theme.of(context).colorScheme;
  // ignore: no_leading_underscores_for_local_identifiers
  Color _backgroundColor = backgroundColor ??
      (brightness != null
          ? AppColors.fromBrightness(brightness).highlight
          : scheme.surfaceContainerHigh);
  Color textColor = brightness != null
      ? AppColors.fromBrightness(brightness).text
      : scheme.onSurface;

  // Newer Flutter keeps a SnackBar with an action on screen until it is
  // tapped (persist defaults to true then). Ours always go away by themselves;
  // the action is a button inside our own rounded box.
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (actionLabel != null && onAction != null) {
    content = Row(
      children: [
        Expanded(child: content),
        const SizedBox(width: 8.0),
        TextButton(
          style: TextButton.styleFrom(
            foregroundColor: scheme.primary,
            visualDensity: VisualDensity.compact,
          ),
          onPressed: () {
            messenger?.hideCurrentSnackBar();
            onAction();
          },
          child: Text(actionLabel,
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }

  return SnackBar(
    persist: false,
    duration: duration ?? const Duration(seconds: 4),
    content: Container(
      decoration: BoxDecoration(
        color: _backgroundColor,
        borderRadius: BorderRadius.circular(14.0),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: .15), blurRadius: 4.0)
        ],
      ),
      padding: const EdgeInsets.all(12.0),
      child: DefaultTextStyle(
        style: Theme.of(context)
            .textTheme
            .bodyMedium!
            .copyWith(color: textColor, fontWeight: FontWeight.w500),
        child: content,
      ),
    ),
    backgroundColor: const Color(0x00000000),
    elevation: 0,
    padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
  );
}
