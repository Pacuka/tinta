import 'package:folio/theme/glass.dart';
import 'package:flutter/material.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/colors.dart';
import 'package:folio_mobile_ui/common/bottom_sheet_menu/rounded_bottom_sheet.dart';
import 'package:folio_mobile_ui/common/panel/panel_button.dart';
import 'package:folio_mobile_ui/common/tinta_switch.dart';
import 'package:provider/provider.dart';

import 'more_tiles.i18n.dart';

/// The Több menu tiles, in their default order. Some only appear when they
/// have content (parents, questionnaires…); hiding one hides it for good.
const moreTileIds = [
  "children",
  "consulting",
  "class_master",
  "questionnaires",
  "programs",
  "kreta_notes",
  "certificates",
  "school_calendar",
  "settings",
];

const _icons = {
  "children": Icons.family_restroom_rounded,
  "consulting": Icons.event_available_rounded,
  "class_master": Icons.person_pin_rounded,
  "questionnaires": Icons.rate_review_rounded,
  "programs": Icons.theater_comedy_rounded,
  "kreta_notes": Icons.sticky_note_2_rounded,
  "certificates": Icons.workspace_premium_rounded,
  "school_calendar": Icons.calendar_month_rounded,
  "settings": Icons.settings_rounded,
};

/// Settings row that opens the Több tiles editor.
class MenuMoreTiles extends StatelessWidget {
  const MenuMoreTiles({super.key, required this.borderRadius});

  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context).text.withValues(alpha: 0.95);
    return PanelButton(
      onPressed: () => showRoundedModalBottomSheet(context,
          showHandle: true, child: const _MoreTilesSheet()),
      title: Text("more_tiles".i18n),
      leading: Icon(Icons.grid_view_rounded, size: 22.0, color: c),
      trailing: Icon(Icons.keyboard_arrow_right_rounded, size: 22.0, color: c),
      borderRadius: borderRadius,
    );
  }
}

class _MoreTilesSheet extends StatefulWidget {
  const _MoreTilesSheet();

  @override
  State<_MoreTilesSheet> createState() => _MoreTilesSheetState();
}

class _MoreTilesSheetState extends State<_MoreTilesSheet> {
  late List<String> _order;
  late Set<String> _hidden;

  @override
  void initState() {
    super.initState();
    final cfg =
        Provider.of<SettingsProvider>(context, listen: false).moreTiles;
    _order = cfg.sort(moreTileIds);
    _hidden = {...cfg.hidden};
  }

  void _save() => Provider.of<SettingsProvider>(context, listen: false).update(
      moreTiles: MoreTilesConfig(order: _order, hidden: _hidden).toJson());

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = AppColors.of(context).text;
    return ConstrainedBox(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4.0, 8.0, 4.0, 4.0),
              child: Text("more_tiles".i18n,
                  style: TextStyle(
                      fontSize: 20.0,
                      fontWeight: FontWeight.w700,
                      color: text)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4.0, 0, 4.0, 14.0),
              child: Text("more_tiles_hint".i18n,
                  style: TextStyle(
                      fontSize: 12.5, color: text.withValues(alpha: 0.55))),
            ),
            Flexible(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.fromBorderSide(glassHairline(context)),
                  color: scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(18.0),
                ),
                child: ReorderableListView.builder(
                  shrinkWrap: true,
                  itemCount: _order.length,
                  onReorderItem: (oldIndex, newIndex) {
                    setState(() {
                      final id = _order.removeAt(oldIndex);
                      _order.insert(newIndex, id);
                    });
                    _save();
                  },
                  itemBuilder: (context, i) {
                    final id = _order[i];
                    final locked = id == MoreTilesConfig.alwaysShown;
                    final shown = !_hidden.contains(id);
                    return ListTile(
                      key: ValueKey(id),
                      leading: Icon(_icons[id],
                          color: scheme.onSurface
                              .withValues(alpha: shown ? 0.9 : 0.3)),
                      title: Text("tile_$id".i18n,
                          style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: text.withValues(alpha: shown ? 0.95 : 0.4))),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TintaSwitch(
                            value: shown,
                            activeColor: scheme.secondary,
                            onChanged: locked
                                ? null
                                : (v) {
                                    setState(() => v
                                        ? _hidden.remove(id)
                                        : _hidden.add(id));
                                    _save();
                                  },
                          ),
                          ReorderableDragStartListener(
                            index: i,
                            child: Padding(
                              padding: const EdgeInsets.only(left: 6.0),
                              child: Icon(Icons.drag_handle_rounded,
                                  color: scheme.onSurface
                                      .withValues(alpha: 0.4)),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
