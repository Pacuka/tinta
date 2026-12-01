import 'package:i18n_extension/i18n_extension.dart';

extension Localization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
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

