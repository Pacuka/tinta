import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// When the date lists (home page, day panels) may animate items in and out.
///
/// On a cold start the list first shows what the database had, then every
/// provider of the sync lands one after the other. Each one slid new items
/// in with a 500 ms size animation, and every frame of it laid the whole
/// list out again: the cards "slid around" and the start stuttered (Redmi,
/// 2026-12-20: frames of 40-76 ms for about a second). So while the app
/// starts and while a sync runs, changes land at once, without animation.
/// A change made at any other time (e.g. hiding an item) still animates.
class ListMotion {
  ListMotion._();

  static bool _starting = true;
  static int _syncs = 0;

  /// True while changes should land without animation.
  static bool get calm => _starting || _syncs > 0;

  static const Duration _normal = Duration(milliseconds: 500);

  /// Insert / remove / update duration for the animated lists.
  static Duration get duration => calm ? Duration.zero : _normal;

  @visibleForTesting
  static void reset() {
    _starting = true;
    _syncs = 0;
  }

  /// A sync starts: what it brings lands without animation.
  static void syncStarted() => _syncs++;

  /// A sync ended. The last provider's rebuild may still be pending, so
  /// animations come back only after the next two frames.
  static void syncEnded() {
    void release() {
      if (_syncs > 0) _syncs--;
      _starting = false;
    }

    try {
      final s = SchedulerBinding.instance;
      s.endOfFrame.then((_) => s.endOfFrame).then((_) => release());
    } catch (_) {
      release(); // no binding (plain unit test)
    }
  }
}
