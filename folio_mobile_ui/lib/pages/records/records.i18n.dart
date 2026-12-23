import 'package:i18n_extension/i18n_extension.dart';

extension RecordsLocalization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "kreta_notes": "Notes from teachers",
          "kreta_notes_empty": "You have no notes from teachers.",
          "certificates": "Half-year and final grades",
          "certificates_short": "Report grades",
          "endYear": "Final grades",
          "halfYear": "Half-year grades",
          "fourthQ": "4th quarter",
          "thirdQ": "3rd quarter",
          "secondQ": "2nd quarter",
          "firstQ": "1st quarter",
          "levelExam": "Equivalency exam",
        },
        "hu-HU": {
          "kreta_notes": "Feljegyzések",
          "kreta_notes_empty": "Nincs feljegyzésed.",
          "certificates": "Félévi és év végi jegyek",
          // \u00AD: where a narrow Több tile may break the word
          "certificates_short": "Bizonyítvány\u00ADjegyek",
          "endYear": "Év végi jegyek",
          "halfYear": "Félévi jegyek",
          "fourthQ": "4. negyedév",
          "thirdQ": "3. negyedév",
          "secondQ": "2. negyedév",
          "firstQ": "1. negyedév",
          "levelExam": "Osztályozó vizsga",
        },
        "de-DE": {
          "kreta_notes": "Vermerke",
          "kreta_notes_empty": "Du hast keine Vermerke.",
          "certificates": "Halbjahres- und Jahresnoten",
          "certificates_short": "Zeugnisnoten",
          "endYear": "Jahresnoten",
          "halfYear": "Halbjahresnoten",
          "fourthQ": "4. Quartal",
          "thirdQ": "3. Quartal",
          "secondQ": "2. Quartal",
          "firstQ": "1. Quartal",
          "levelExam": "Einstufungsprüfung",
        },
      };

  String get i18n => localize(this, _t);
}

/// For files that already import another `.i18n` extension.
String recordsText(String key) => key.i18n;
