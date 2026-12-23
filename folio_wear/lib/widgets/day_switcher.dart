import 'package:flutter/material.dart';
import '../theme/wear_theme.dart';
import 'edge_fade.dart';

/// Steps through the days of the timetable: arrows, or a swipe on the name.
/// Tapping the name goes back to the starting day.
class DaySwitcher extends StatelessWidget {
  final String label;
  final bool isHome;

  /// Null at the first and the last known day.
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback onHome;

  const DaySwitcher({
    super.key,
    required this.label,
    required this.isHome,
    required this.onPrevious,
    required this.onNext,
    required this.onHome,
  });

  /// A slower drag than this is not meant as a swipe.
  static const _swipeVelocity = 100.0;

  @override
  Widget build(BuildContext context) => EdgeFade(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0.0;
            if (v <= -_swipeVelocity) onNext?.call();
            if (v >= _swipeVelocity) onPrevious?.call();
          },
          child: Row(
            children: [
              _Arrow(Icons.chevron_left_rounded, 'Előző nap', onPrevious),
              Expanded(
                child: GestureDetector(
                  onTap: isHome ? null : onHome,
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6.0, vertical: 8.0),
                    decoration: BoxDecoration(
                      color: isHome ? WearColors.cobalt : WearColors.surface,
                      borderRadius: BorderRadius.circular(99.0),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _Arrow(Icons.chevron_right_rounded, 'Következő nap', onNext),
            ],
          ),
        ),
      );
}

class _Arrow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const _Arrow(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: onTap != null,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox(
            width: 46.0,
            height: 46.0,
            child: Icon(icon,
                size: 30.0,
                color: onTap == null
                    ? WearColors.muted.withValues(alpha: 0.25)
                    : WearColors.inkLight),
          ),
        ),
      );
}
