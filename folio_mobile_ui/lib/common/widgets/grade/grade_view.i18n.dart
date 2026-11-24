import 'package:i18n_extension/i18n_extension.dart';

extension Localization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "value": "Value",
          "date": "Date",
          "description": "Description",
          "mode": "Type",
          "impact": "Effect on average",
        },
        "hu-HU": {
          "value": "Érték",
          "date": "Írás ideje",
          "description": "Leírás",
          "mode": "Típus",
          "impact": "Hatás az átlagra",
        },
        "de-DE": {
          "value": "Notenwert",
          "date": "Prüfungszeit",
          "description": "Bezeichnung",
          "mode": "Typ",
          "impact": "Wirkung auf den Durchschnitt",
        }
      };

  String get i18n => localize(this, _t);
  String fill(List<Object> params) => localizeFill(this, params);
  String plural(int value) => localizePlural(value, this, _t);
  String version(Object modifier) => localizeVersion(modifier, this, _t);
}

