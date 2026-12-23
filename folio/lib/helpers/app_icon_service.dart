import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:folio/helpers/seasonal_icon.dart';
import 'package:folio_kreta_api/models/school_calendar.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ünnepi ikonok váltása (egyelőre csak Androidon).
///
/// A váltás akkor történik, amikor az app a háttérbe kerül: egyes indítók
/// váltáskor bezárják az appot vagy újrarajzolják a kezdőképernyőt.
class AppIconService {
  AppIconService._();

  static const _channel = MethodChannel('app.zan1456.folio/app_icon');
  static const _legacyKey = 'seasonal_icons'; // régi igen/nem kapcsoló
  static const _choiceKey = 'app_icon_choice';

  /// Automatikus: ünnepi + születésnapi ikonok a naptár szerint.
  static const String auto = 'auto';

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// A választott ikon: [auto], vagy egy fix ikon ([kDefaultIcon] vagy
  /// [kSeasonalIcons] egyike), ami marad, amíg át nem állítják.
  static Future<String> choice() async {
    try {
      final p = await SharedPreferences.getInstance();
      final c = p.getString(_choiceKey);
      if (c == auto || c == kDefaultIcon || kSeasonalIcons.contains(c)) {
        return c!;
      }
      // aki a régi kapcsolót kikapcsolta, annál maradjon az alapikon
      return p.getBool(_legacyKey) == false ? kDefaultIcon : auto;
    } catch (_) {
      return auto;
    }
  }

  /// The icon in use, for the logo inside the app.
  static final ValueNotifier<String> shown = ValueNotifier(kDefaultIcon);

  static Iterable<DateTime> _birthdays = const [];
  static List<SchoolCalendarDay> _days = const [];

  /// Works out [shown] again (start, coming back to the app, new choice).
  static Future<void> refreshShown(
      {List<SchoolCalendarDay>? days, Iterable<DateTime>? birthdays}) async {
    if (!supported) return;
    _days = days ?? _days;
    _birthdays = birthdays ?? _birthdays;
    shown.value = await _wanted(_days, _birthdays);
  }

  static Future<String> _wanted(
      List<SchoolCalendarDay> days, Iterable<DateTime> birthdays) async {
    final now = DateTime.now();
    final c = await choice();
    return c != auto
        ? c
        : seasonalIconFor(now,
            graduation: graduationFromCalendar(days, now.year),
            birthdays: birthdays);
  }

  static Future<void> setChoice(String c) async {
    try {
      await (await SharedPreferences.getInstance()).setString(_choiceKey, c);
    } catch (_) {}
    await refreshShown();
  }

  /// A ballagási hetek a saját iskola tanévrendjéből (ha betöltött).
  static List<(DateTime, DateTime)>? graduationFromCalendar(
      List<SchoolCalendarDay> days, int year) {
    DateTime? find(String type) {
      for (final d in days) {
        if (d.type == type && d.date.year == year) return d.date;
      }
      return null;
    }

    final seniors = find('utolso_tanitasi_nap_a_vegzos_evfolyamokon');
    final last = find('utolso_tanitasi_nap');
    if (seniors == null && last == null) return null;
    return graduationSpans(seniorsLastDay: seniors, lastSchoolDay: last);
  }

  /// Beállítja a mai napra járó ikont, ha még nem az látszik.
  static Future<void> apply(
      {List<SchoolCalendarDay> days = const [],
      Iterable<DateTime> birthdays = const []}) async {
    if (!supported) return;
    try {
      final wanted = await _wanted(days, birthdays);
      final current = await _channel.invokeMethod<String>('current');
      if (current != wanted) {
        await _channel.invokeMethod('set', {'name': wanted});
      }
    } catch (e) {
      if (kDebugMode) print('app icon: $e');
    }
  }
}
