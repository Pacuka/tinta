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
  static const _prefKey = 'seasonal_icons';

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// A Beállítások kapcsolója; alapból bekapcsolva.
  static Future<bool> enabled() async {
    try {
      return (await SharedPreferences.getInstance()).getBool(_prefKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> setEnabled(bool on) async {
    try {
      await (await SharedPreferences.getInstance()).setBool(_prefKey, on);
    } catch (_) {}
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
      final now = DateTime.now();
      final wanted = await enabled()
          ? seasonalIconFor(now,
              graduation: graduationFromCalendar(days, now.year),
              birthdays: birthdays)
          : kDefaultIcon;
      final current = await _channel.invokeMethod<String>('current');
      if (current != wanted) {
        await _channel.invokeMethod('set', {'name': wanted});
      }
    } catch (e) {
      if (kDebugMode) print('app icon: $e');
    }
  }
}
