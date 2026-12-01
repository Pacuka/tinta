import 'package:i18n_extension/i18n_extension.dart';

extension AppIconLocalization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "app_icon": "App icon",
          "app_icon_auto": "Automatic",
          "app_icon_auto_sub": "holidays and birthdays",
          "app_icon_hint": "The icon changes when you leave the app.",
          "icon_alap": "Default",
          "icon_szulinap": "Birthday",
          "icon_szilveszter": "New Year's Eve",
          "icon_tel": "Winter",
          "icon_valentin": "Valentine's",
          "icon_kokarda": "March 15",
          "icon_husvet": "Easter",
          "icon_ballagas": "Graduation",
          "icon_froccs": "Aug 20 · Oct 23",
          "icon_halloween": "Halloween",
          "icon_karacsony": "Santa hat",
          "icon_fenyo": "Christmas tree",
        },
        "hu-HU": {
          "app_icon": "Appikon",
          "app_icon_auto": "Automatikus",
          "app_icon_auto_sub": "ünnepek és szülinap",
          "app_icon_hint": "Az ikon akkor vált, amikor kilépsz az appból.",
          "icon_alap": "Alap",
          "icon_szulinap": "Szülinap",
          "icon_szilveszter": "Szilveszter",
          "icon_tel": "Tél",
          "icon_valentin": "Valentin-nap",
          "icon_kokarda": "Március 15.",
          "icon_husvet": "Húsvét",
          "icon_ballagas": "Ballagás",
          "icon_froccs": "Aug. 20. · okt. 23.",
          "icon_halloween": "Halloween",
          "icon_karacsony": "Mikulás",
          "icon_fenyo": "Karácsonyfa",
        },
        "de-DE": {
          "app_icon": "App-Symbol",
          "app_icon_auto": "Automatisch",
          "app_icon_auto_sub": "Feiertage und Geburtstag",
          "app_icon_hint": "Das Symbol wechselt, wenn du die App verlässt.",
          "icon_alap": "Standard",
          "icon_szulinap": "Geburtstag",
          "icon_szilveszter": "Silvester",
          "icon_tel": "Winter",
          "icon_valentin": "Valentinstag",
          "icon_kokarda": "15. März",
          "icon_husvet": "Ostern",
          "icon_ballagas": "Abschluss",
          "icon_froccs": "20. Aug. · 23. Okt.",
          "icon_halloween": "Halloween",
          "icon_karacsony": "Nikolaus",
          "icon_fenyo": "Weihnachtsbaum",
        },
      };

  String get iconI18n => localize(this, _t);
}
