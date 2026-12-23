import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Phones stay upright, big screens (tablet, unfolded foldable) may turn.
class AppOrientation {
  static bool? _large;

  /// The display itself, not the window: a portrait-locked app on a sideways
  /// tablet only gets a narrow, letterboxed window.
  static bool isLargeDisplay() {
    final displays = WidgetsBinding.instance.platformDispatcher.displays;
    if (displays.isEmpty) return false;
    final d = displays.first;
    return isLarge(d.size, d.devicePixelRatio);
  }

  static bool isLarge(Size physical, double ratio) =>
      ratio > 0 && physical.shortestSide / ratio >= 600;

  /// Back to the app's normal rule (start, or leaving a full-screen page).
  static Future<void> restore() {
    final large = _large = isLargeDisplay();
    return SystemChrome.setPreferredOrientations(
        large ? const [] : const [DeviceOrientation.portraitUp]);
  }

  /// A foldable was opened or closed, or the size was unknown at start.
  static void sync() {
    if (_large != isLargeDisplay()) restore();
  }
}
