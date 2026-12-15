import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Icons that look different on iPhone: there the Apple shapes, so iOS
/// users don't see Android's share or "three dots" icons.
class AdaptiveIcons {
  static bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  static IconData get share =>
      _ios ? Icons.ios_share_rounded : Icons.share_rounded;
  static IconData get more =>
      _ios ? Icons.more_horiz_rounded : Icons.more_vert_rounded;
  static IconData get back =>
      _ios ? Icons.arrow_back_ios_new_rounded : Icons.arrow_back_rounded;
}
