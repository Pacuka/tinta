import 'package:i18n_extension/i18n_extension.dart';

extension ThemeShareLocalization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "theme_share": "Share my theme",
          "theme_share_sub": "As a code you can send anywhere",
          "theme_paste": "Load a theme from a code",
          "theme_paste_sub": "Paste a code someone sent you",
          "theme_share_subject": "Tinta theme",
          "theme_share_text":
              "My Tinta theme. Settings › Appearance › Load a theme from a code:\n%s",
          "theme_paste_title": "Load a theme",
          "theme_paste_hint":
              "Paste the code here. It only contains colours.",
          "theme_paste_apply": "Load",
          "theme_code_bad": "This isn't a Tinta theme code.",
          "theme_code_ok": "Theme loaded",
          "own_theme": "My own theme",
          "own_theme_sub": "Background, panel, accent and text colours",
          "grade_colors": "Grade colours",
          "grade_colors_sub": "The colour of each grade from 1 to 5",
          "cancel": "Cancel",
        },
        "hu-HU": {
          "theme_share": "Témám megosztása",
          "theme_share_sub": "Kódként, amit bárhová elküldhetsz",
          "theme_paste": "Téma betöltése kódból",
          "theme_paste_sub": "Illeszd be a kódot, amit kaptál",
          "theme_share_subject": "Tinta-téma",
          "theme_share_text":
              "Az én Tinta-témám. Beállítások › Megjelenés › Téma betöltése kódból:\n%s",
          "theme_paste_title": "Téma betöltése",
          "theme_paste_hint":
              "Illeszd be ide a kódot. Csak színek vannak benne.",
          "theme_paste_apply": "Betöltés",
          "theme_code_bad": "Ez nem Tinta-témakód.",
          "theme_code_ok": "Téma betöltve",
          "own_theme": "Saját téma",
          "own_theme_sub": "Háttér, panelek, színtónus és szöveg színe",
          "grade_colors": "Jegyszínek",
          "grade_colors_sub": "Milyen színű az 1-es, 2-es… 5-ös",
          "cancel": "Mégse",
        },
        "de-DE": {
          "theme_share": "Mein Design teilen",
          "theme_share_sub": "Als Code, den du überallhin schicken kannst",
          "theme_paste": "Design aus Code laden",
          "theme_paste_sub": "Füge einen Code ein, den du bekommen hast",
          "theme_share_subject": "Tinta-Design",
          "theme_share_text":
              "Mein Tinta-Design. Einstellungen › Aussehen › Design aus Code laden:\n%s",
          "theme_paste_title": "Design laden",
          "theme_paste_hint":
              "Füge den Code hier ein. Er enthält nur Farben.",
          "theme_paste_apply": "Laden",
          "theme_code_bad": "Das ist kein Tinta-Designcode.",
          "theme_code_ok": "Design geladen",
          "own_theme": "Eigenes Design",
          "own_theme_sub": "Farben für Hintergrund, Felder, Akzent und Text",
          "grade_colors": "Notenfarben",
          "grade_colors_sub": "Die Farbe jeder Note von 1 bis 5",
          "cancel": "Abbrechen",
        },
      };

  String get themeI18n => localize(this, _t);
}
