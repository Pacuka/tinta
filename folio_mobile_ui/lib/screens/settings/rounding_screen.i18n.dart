import 'package:i18n_extension/i18n_extension.dart';

extension RoundingLocalization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "rounding": "Rounding",
          "rounding_about":
              "The average is rounded to a mark from this number.",
          "rounding_from": "from",
          "rounding_range": "Between %s and %s",
          "rounding_save": "Save",
          "rounding_reset": "Reset",
          "rounding_general": "Use the general rule",
          "rounding_subjects": "Different in a subject",
          "rounding_subjects_about":
              "If a teacher rounds differently, set it for that subject here.",
          "rounding_as_general": "Same as the general rule",
        },
        "hu-HU": {
          "rounding": "Kerekítés",
          "rounding_about": "Ettől az átlagtól jár az adott jegy.",
          "rounding_from": "legalább",
          "rounding_range": "%s és %s közötti szám legyen",
          "rounding_save": "Mentés",
          "rounding_reset": "Alaphelyzet",
          "rounding_general": "Vissza az általánosra",
          "rounding_subjects": "Eltérő tantárgyak",
          "rounding_subjects_about":
              "Ha egy tanár máshogy kerekít, itt külön beállítható.",
          "rounding_as_general": "Az általános szerint",
        },
        "de-DE": {
          "rounding": "Rundung",
          "rounding_about": "Ab diesem Durchschnitt gibt es die Note.",
          "rounding_from": "ab",
          "rounding_range": "Zwischen %s und %s",
          "rounding_save": "Speichern",
          "rounding_reset": "Zurücksetzen",
          "rounding_general": "Allgemeine Regel verwenden",
          "rounding_subjects": "Abweichende Fächer",
          "rounding_subjects_about":
              "Wenn eine Lehrkraft anders rundet, hier für das Fach einstellen.",
          "rounding_as_general": "Wie allgemein",
        },
      };

  String get i18n => localize(this, _t);
  String fill(List<Object> params) => localizeFill(this, params);
}
