import 'package:i18n_extension/i18n_extension.dart';

extension Localization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "KRETA API error title": "KRÉTA is having trouble",
          "KRETA API error body":
              "KRÉTA's server sent an error or got too many requests. It isn't Tinta's fault and usually goes away by itself in a few minutes. Until then you see the data you already have.",
          "KRETA Maintenance title": "KRÉTA maintenance",
          "KRETA Maintenance body":
              "KRÉTA is being maintained right now, so nothing can be updated. Your saved data is still here; it refreshes once KRÉTA is back.",
          "Syncing data": "Syncing data...",
          "KRETA Maintenance": "KRETA Maintenance",
          "KRETA API error": "KRETA API Error",
          "No connection": "No connection",
          "Session expired": "Login expired – tap to log in again",
          "Session expired title": "Login expired",
          "Session expired body":
              "KRÉTA no longer accepts this login, so nothing can be updated. Log in again and everything works as before.",
          "Log in": "Log in",
          "Cancel": "Cancel",
        },
        "hu-HU": {
          "KRETA API error title": "A KRÉTA most nem bírja",
          "KRETA API error body":
              "A KRÉTA szervere hibát adott, vagy túl sok kérést kapott. Ez nem a Tinta hibája, és általában pár perc alatt magától elmúlik. Addig a már letöltött adataidat látod.",
          "KRETA Maintenance title": "KRÉTA-karbantartás",
          "KRETA Maintenance body":
              "A KRÉTA-t éppen karbantartják, ezért most semmi sem frissül. A mentett adataid megvannak, és amint a KRÉTA visszajön, frissülnek.",
          "Syncing data": "Adatok frissítése...",
          "KRETA Maintenance": "KRÉTA karbantartás (megint…)",
          "KRETA API error": "A KRÉTA megint elfáradt",
          "No connection": "Nincs kapcsolat",
          "Session expired": "Lejárt a belépésed – koppints ide",
          "Session expired title": "Lejárt a belépésed",
          "Session expired body":
              "A KRÉTA már nem fogadja el ezt a belépést, ezért semmi sem frissül. Jelentkezz be újra, és minden a megszokott módon működik.",
          "Log in": "Bejelentkezés",
          "Cancel": "Mégsem",
        },
        "de-DE": {
          "KRETA API error title": "KRÉTA hat Probleme",
          "KRETA API error body":
              "Der KRÉTA-Server hat einen Fehler gemeldet oder zu viele Anfragen bekommen. Das liegt nicht an Tinta und geht meist nach ein paar Minuten von selbst vorbei. Bis dahin siehst du die bereits geladenen Daten.",
          "KRETA Maintenance title": "KRÉTA-Wartung",
          "KRETA Maintenance body":
              "KRÉTA wird gerade gewartet, daher wird nichts aktualisiert. Deine gespeicherten Daten bleiben; sie werden aktualisiert, sobald KRÉTA zurück ist.",
          "Syncing data": "Daten aktualisieren...",
          "KRETA Maintenance": "KRETA Wartung",
          "KRETA API error": "KRETA API Fehler",
          "No connection": "Keine Verbindung",
          "Session expired": "Anmeldung abgelaufen – tippen",
          "Session expired title": "Anmeldung abgelaufen",
          "Session expired body":
              "KRÉTA akzeptiert diese Anmeldung nicht mehr. Melde dich erneut an.",
          "Log in": "Anmelden",
          "Cancel": "Abbrechen",
        },
      };

  String get i18n => localize(this, _t);
  String fill(List<Object> params) => localizeFill(this, params);
  String plural(int value) => localizePlural(value, this, _t);
  String version(Object modifier) => localizeVersion(modifier, this, _t);
}

