import 'package:i18n_extension/i18n_extension.dart';

extension MoreTilesLocalization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "more_tiles": "Több menu tiles",
          "more_tiles_hint":
              "Choose which tiles show and in what order. Some only appear when there is something in them. Settings always stays.",
          "tile_children": "My children",
          "tile_consulting": "Consultation hours",
          "tile_class_master": "Class teacher",
          "tile_questionnaires": "Questionnaires",
          "tile_programs": "Programmes (LÉP / NÉP)",
          "tile_kreta_notes": "Notes from teachers",
          "tile_certificates": "Report grades",
          "tile_school_calendar": "School year calendar",
          "tile_settings": "Settings",
        },
        "hu-HU": {
          "more_tiles": "A Több menü csempéi",
          "more_tiles_hint":
              "Válaszd ki, melyik csempe látsszon és milyen sorrendben. Némelyik csak akkor jelenik meg, ha van benne valami. A Beállítások mindig ott marad.",
          "tile_children": "Gyerekeim",
          "tile_consulting": "Fogadóórák",
          "tile_class_master": "Osztályfőnök",
          "tile_questionnaires": "Kérdőívek",
          "tile_programs": "Programok (LÉP / NÉP)",
          "tile_kreta_notes": "Feljegyzések",
          "tile_certificates": "Bizonyítványjegyek",
          "tile_school_calendar": "Tanév rendje",
          "tile_settings": "Beállítások",
        },
        "de-DE": {
          "more_tiles": "Kacheln im Több-Menü",
          "more_tiles_hint":
              "Wähle, welche Kacheln erscheinen und in welcher Reihenfolge. Manche erscheinen nur, wenn sie Inhalt haben. Einstellungen bleibt immer.",
          "tile_children": "Meine Kinder",
          "tile_consulting": "Sprechstunden",
          "tile_class_master": "Klassenlehrer",
          "tile_questionnaires": "Umfragen",
          "tile_programs": "Programme (LÉP / NÉP)",
          "tile_kreta_notes": "Vermerke",
          "tile_certificates": "Zeugnisnoten",
          "tile_school_calendar": "Schuljahreskalender",
          "tile_settings": "Einstellungen",
        },
      };

  String get i18n => localize(this, _t);
}
