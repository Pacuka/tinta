import 'dart:io' show Platform;
import 'dart:ui' show DisplayFeature, DisplayFeatureType, DisplayFeatureState;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:folio/theme/glass.dart';
import 'package:folio/helpers/app_icon_service.dart';
import 'package:folio_mobile_ui/screens/settings/app_icon_picker.dart';
import 'package:folio_mobile_ui/screens/navigation/more_menu.dart';
import 'package:folio_mobile_ui/screens/navigation/navbar_item.dart';

// Big screens (tablet, unfolded foldable). Phones never get here: everything
// starts from [useLargeLayout].

/// From this width the left sidebar replaces the floating bottom bar.
const double kSidebarBreakpoint = 900.0;
const double kSidebarWidth = 232.0;

/// Width of a single-column page next to the sidebar.
const double kPageWidth = 760.0;

/// Pages with two columns (home, grades) get more room.
const double kWidePageWidth = 1280.0;

/// A page this wide shows its two columns.
const double kTwoColumnWidth = 880.0;

/// The column with today's cards on the right.
const double kSideColumnWidth = 380.0;

/// Width of the page and whether the side column fits next to it, in the
/// [room] beside the sidebar. [twoColumn]: the page fills the room itself.
({double page, bool sideColumn}) largePageLayout(double room,
    {required bool twoColumn}) {
  if (twoColumn) return (page: room.clamp(0.0, kWidePageWidth), sideColumn: false);
  final side = room >= kTwoColumnWidth;
  return (
    page: (side ? room - kSideColumnWidth : room).clamp(0.0, kPageWidth),
    sideColumn: side,
  );
}

/// Test hook: the tests run on a computer, where the platform check fails.
@visibleForTesting
bool? debugLargeLayout;

/// Tablet or unfolded foldable. A phone turned sideways is not one.
bool useLargeLayout(BuildContext context) =>
    (debugLargeLayout ?? (Platform.isAndroid || Platform.isIOS)) &&
    MediaQuery.sizeOf(context).shortestSide >= 600;

bool useSidebar(BuildContext context) =>
    useLargeLayout(context) &&
    MediaQuery.sizeOf(context).width >= kSidebarBreakpoint;

bool useTwoColumns(BuildContext context) =>
    useLargeLayout(context) &&
    MediaQuery.sizeOf(context).width >= kTwoColumnWidth;

/// Keeps a phone-width column in the middle of a big screen, for
/// screens without a layout of their own (settings, login).
class PhoneColumn extends StatelessWidget {
  const PhoneColumn({
    super.key,
    required this.child,
    this.maxWidth = 720.0,
    this.color,
  });

  final Widget child;
  final double maxWidth;

  /// Colour beside the column; defaults to the page's own.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (!useLargeLayout(context) || mq.size.width <= maxWidth) return child;
    return ColoredBox(
      color: color ?? Theme.of(context).scaffoldBackgroundColor,
      child: _SideTouches(
        columnWidth: maxWidth,
        child: Center(
          child: SizedBox(
            width: maxWidth,
            child: MediaQuery(
              data: mq.copyWith(size: Size(maxWidth, mq.size.height)),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Lets the empty space beside the column scroll the page: a touch there
/// counts as one on the column's edge, where there are no buttons.
class _SideTouches extends SingleChildRenderObjectWidget {
  const _SideTouches({required this.columnWidth, required super.child});

  final double columnWidth;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderSideTouches(columnWidth);

  @override
  void updateRenderObject(
      BuildContext context, _RenderSideTouches renderObject) {
    renderObject.columnWidth = columnWidth;
  }
}

class _RenderSideTouches extends RenderProxyBox {
  _RenderSideTouches(this.columnWidth);

  double columnWidth;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    final left = (size.width - columnWidth) / 2;
    final x = position.dx.clamp(left + 1, left + columnWidth - 1);
    return result.addWithPaintOffset(
      offset: Offset(position.dx - x, 0),
      position: position,
      hitTest: (result, moved) => super.hitTest(result, position: moved),
    );
  }
}

class LargeSidebar extends StatelessWidget {
  const LargeSidebar({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    required this.extras,
    required this.selectedExtra,
    required this.onExtra,
    required this.profileItem,
    required this.onProfile,
  });

  /// The main pages (same order as the bottom bar).
  final List<NavItem> items;
  final int selectedIndex;
  final void Function(int index) onSelected;

  /// What the phone keeps in the "Több" menu.
  final List<MoreEntry> extras;
  final String? selectedExtra;
  final void Function(MoreEntry entry) onExtra;

  /// The student, pinned to the bottom.
  final NavItem profileItem;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final glass = isGlassTheme(context);
    return Container(
      width: kSidebarWidth,
      decoration: BoxDecoration(
        // Üveg: the translucent card colour over the window's backdrop
        color: glass ? cs.surface : cs.surfaceContainerLow,
        border: Border(
          right: glass
              ? glassHairline(context)
              : BorderSide(color: cs.onSurface.withValues(alpha: .08)),
        ),
      ),
      child: SafeArea(
        right: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 20, 12, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    ValueListenableBuilder<String>(
                      valueListenable: AppIconService.shown,
                      builder: (context, id, _) => AppIconPreview(id, size: 36),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      "Tinta",
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (int i = 0; i < items.length; i++)
                      _SidebarTile(
                        item: items[i],
                        active: selectedExtra == null && i == selectedIndex,
                        onTap: () => onSelected(i),
                      ),
                    Divider(
                      height: 17,
                      indent: 14,
                      endIndent: 14,
                      color: cs.onSurface.withValues(alpha: .08),
                    ),
                    for (final e in extras)
                      _SidebarTile(
                        dense: true,
                        item: _extraItem(e, cs),
                        badge: e.badge,
                        active: e.id == selectedExtra,
                        onTap: () => onExtra(e),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _SidebarTile(item: profileItem, active: false, onTap: onProfile),
            ],
          ),
        ),
      ),
    );
  }
}

NavItem _extraItem(MoreEntry e, ColorScheme cs) => NavItem(
      // the soft hyphen is for the narrow menu tiles
      title: e.title.replaceAll("\u00AD", ""),
      icon: Icon(e.icon, size: 22, color: cs.onSurfaceVariant),
      activeIcon: Icon(e.icon, size: 22, color: cs.secondary),
    );

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.item,
    required this.active,
    required this.onTap,
    this.dense = false,
    this.badge = 0,
  });

  final bool dense;
  final int badge;
  final NavItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = active ? cs.onSecondaryContainer : cs.onSurfaceVariant;
    return Padding(
      padding: EdgeInsets.only(bottom: dense ? 2 : 4),
      child: MergeSemantics(
          child: Semantics(
              button: true,
              selected: active,
              child: Material(
                color: active ? cs.secondaryContainer : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: onTap,
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: 14, vertical: dense ? 9 : 12),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 28,
                          child: Center(
                              child: active ? item.activeIcon : item.icon),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            item.title,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: fg,
                              fontSize: dense ? 14 : 15,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w600,
                            ),
                          ),
                        ),
                        if (badge > 0) Badge(label: Text('$badge')),
                      ],
                    ),
                  ),
                ),
              ))),
    );
  }
}

/// Whether the sidebar is on screen right now (set by the
/// navigation screen; false while a full page such as settings covers it).
final ValueNotifier<bool> sidebarShown = ValueNotifier<bool>(false);

/// Wraps the whole app (above the root navigator). While the sidebar is
/// shown, it is reported as a display feature (like a foldable's hinge):
/// Flutter then places every bottom sheet and dialog in the area right of
/// it, while the dimming barrier still covers the whole window. Sheets
/// are as wide there as a [PhoneColumn] page.
class LargePopupArea extends StatelessWidget {
  const LargePopupArea({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!useLargeLayout(context)) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: sidebarShown,
      builder: (context, shown, child) {
        if (!shown) return child!;
        final mq = MediaQuery.of(context);
        final theme = Theme.of(context);
        return MediaQuery(
          data: mq.copyWith(
            displayFeatures: [
              ...mq.displayFeatures,
              DisplayFeature(
                bounds: Rect.fromLTWH(0, 0, kSidebarWidth, mq.size.height),
                type: DisplayFeatureType.hinge,
                state: DisplayFeatureState.unknown,
              ),
            ],
          ),
          child: Theme(
            data: theme.copyWith(
              bottomSheetTheme: theme.bottomSheetTheme.copyWith(
                constraints: const BoxConstraints(maxWidth: 720),
              ),
            ),
            child: child!,
          ),
        );
      },
      child: child,
    );
  }
}

/// On a big screen the message bars are a small box in the middle; full width
/// they covered the sidebar.
class LargeSnackBars extends StatelessWidget {
  const LargeSnackBars({super.key, required this.child});

  static const width = 480.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The same tree on both sides of a fold or a resize, so nothing restarts.
    return Theme(
      data: useLargeLayout(context)
          ? theme.copyWith(
              snackBarTheme: theme.snackBarTheme.copyWith(
                behavior: SnackBarBehavior.floating,
                width: width,
              ),
            )
          : theme,
      child: child,
    );
  }
}
