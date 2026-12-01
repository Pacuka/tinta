import 'package:flutter/material.dart';
import 'package:folio/helpers/app_icon_service.dart';
import 'package:folio/helpers/seasonal_icon.dart';
import 'package:folio_mobile_ui/common/bottom_sheet_menu/rounded_bottom_sheet.dart';

import 'app_icon_picker.i18n.dart';

/// Az ikonok sorrendje a választóban (naptár szerint, elöl a gyakoriak).
const List<String> kPickerIcons = [
  kDefaultIcon,
  'szulinap',
  'karacsony',
  'fenyo',
  'szilveszter',
  'tel',
  'valentin',
  'kokarda',
  'husvet',
  'ballagas',
  'froccs',
  'halloween',
];

/// Kis ikonkép a választóhoz és a Beállítások sorához.
class AppIconPreview extends StatelessWidget {
  const AppIconPreview(this.id, {super.key, this.size = 56});

  final String id;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (id == AppIconService.auto) {
      final cs = Theme.of(context).colorScheme;
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: cs.secondaryContainer,
          borderRadius: BorderRadius.circular(size * .24),
        ),
        child: Icon(Icons.auto_awesome_rounded,
            size: size * .46, color: cs.onSecondaryContainer),
      );
    }
    return Image.asset('assets/images/appikon_$id.png',
        width: size, height: size, filterQuality: FilterQuality.medium);
  }
}

/// A Beállítások sorának címe.
String appIconTitle() => 'app_icon'.iconI18n;

String appIconLabel(String id) =>
    id == AppIconService.auto ? 'app_icon_auto'.iconI18n : 'icon_$id'.iconI18n;

/// Megnyitja a választót; a kiválasztott azonosítóval tér vissza (vagy null).
Future<String?> showAppIconPicker(BuildContext context, String current) =>
    showRoundedModalBottomSheet<String>(
      context,
      child: _AppIconPicker(current: current),
    );

class _AppIconPicker extends StatelessWidget {
  const _AppIconPicker({required this.current});

  final String current;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final ids = [AppIconService.auto, ...kPickerIcons];
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('app_icon'.iconI18n,
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text('app_icon_hint'.iconI18n,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurface.withValues(alpha: .6))),
          const SizedBox(height: 16),
          LayoutBuilder(builder: (context, box) {
            // 4 oszlop, kisebb képernyőn is
            final w = (box.maxWidth - 3 * 10) / 4;
            return Wrap(
              spacing: 10,
              runSpacing: 14,
              children: [
                for (final id in ids)
                  _Item(
                    id: id,
                    width: w,
                    selected: id == current,
                    onTap: () => Navigator.of(context).pop(id),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item(
      {required this.id,
      required this.width,
      required this.selected,
      required this.onTap});

  final String id;
  final double width;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: width,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  width: 2.5,
                  color: selected ? cs.secondary : Colors.transparent,
                ),
              ),
              child: AppIconPreview(id, size: 52),
            ),
            const SizedBox(height: 6),
            Text(
              appIconLabel(id),
              maxLines: 2,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.15,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? cs.secondary
                    : cs.onSurface.withValues(alpha: .8),
              ),
            ),
            if (id == AppIconService.auto)
              Text('app_icon_auto_sub'.iconI18n,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 11,
                      height: 1.1,
                      color: cs.onSurface.withValues(alpha: .5))),
          ],
        ),
      ),
    );
  }
}
