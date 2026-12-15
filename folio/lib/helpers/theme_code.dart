import 'dart:convert';

import 'package:flutter/painting.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/theme/colors/accent.dart';

/// Theme sharing without a server (1.9): the look is packed into a short
/// text code ("TINTA-TEMA-1:…") that can be sent anywhere (Discord, chat)
/// and pasted back. The old reFilc theme server is gone, so this replaces
/// the theme ids.
///
/// The code holds colours only: theme colour, custom colours, Material You
/// seed, grade colours and the glass switch. Nothing personal.

const themeCodePrefix = 'TINTA-TEMA-1:';

class ThemeCode {
  const ThemeCode({
    required this.accent,
    required this.grades,
    this.background,
    this.highlight,
    this.accentColor,
    this.text,
    this.icon,
    this.seed = 0,
    this.glass = false,
  });

  final AccentColor accent;
  final List<Color> grades; // 1..5
  final Color? background, highlight, accentColor, text, icon;
  final int seed; // Material You seed, 0 = from the phone
  final bool glass;

  factory ThemeCode.fromSettings(SettingsProvider s) => ThemeCode(
        accent: s.accentColor,
        grades: s.gradeColors,
        background: s.customBackgroundColor,
        highlight: s.customHighlightColor,
        accentColor: s.customAccentColor,
        text: s.customTextColor,
        icon: s.customIconColor,
        seed: s.adaptiveSeedColor?.toARGB32() ?? 0,
        glass: s.glassEffect,
      );

  /// The text to share.
  String encode() {
    int? c(Color? x) => x?.toARGB32();
    final m = <String, dynamic>{
      'a': accent.name,
      'g': [for (final x in grades) x.toARGB32()],
      if (accent == AccentColor.custom) ...{
        'bg': c(background),
        'hl': c(highlight),
        'ac': c(accentColor),
        'tx': c(text),
        'ic': c(icon),
      },
      if (accent == AccentColor.adaptive && seed != 0) 's': seed,
      if (glass) 'gl': 1,
    }..removeWhere((_, v) => v == null);
    return themeCodePrefix +
        base64Url.encode(utf8.encode(jsonEncode(m))).replaceAll('=', '');
  }

  /// Finds a theme code in [text] (it may sit inside a longer message) and
  /// reads it; null if there is none or it is broken.
  static ThemeCode? tryParse(String text) {
    final match = RegExp('${RegExp.escape(themeCodePrefix)}([A-Za-z0-9_-]+)')
        .firstMatch(text);
    if (match == null) return null;
    try {
      var b64 = match.group(1)!;
      b64 += '=' * ((4 - b64.length % 4) % 4);
      final m = jsonDecode(utf8.decode(base64Url.decode(b64)));
      if (m is! Map) return null;
      final accent = AccentColor.values.asNameMap()[m['a']];
      if (accent == null) return null;
      final g = m['g'];
      if (g is! List || g.length != 5 || g.any((x) => x is! int)) return null;
      Color? c(String k) => m[k] is int ? Color(m[k] as int) : null;
      return ThemeCode(
        accent: accent,
        grades: [for (final x in g) Color(x as int)],
        background: c('bg'),
        highlight: c('hl'),
        accentColor: c('ac'),
        text: c('tx'),
        icon: c('ic'),
        seed: m['s'] is int ? m['s'] as int : 0,
        glass: m['gl'] == 1,
      );
    } catch (_) {
      return null;
    }
  }

  /// Puts this theme into [settings].
  Future<void> apply(SettingsProvider settings) => settings.update(
        accentColor: accent,
        gradeColors: grades,
        customBackgroundColor: background,
        customHighlightColor: highlight,
        customAccentColor: accentColor,
        customTextColor: text,
        customIconColor: icon,
        adaptiveSeedColor: seed,
        glassEffect: glass,
        currentThemeId: '',
        currentThemeDisplayName: '',
        currentThemeCreator: '',
      );
}
