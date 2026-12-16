import 'package:i18n_extension/i18n_extension.dart';

extension Localization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "dkt_level": "Level %s · %s points",
          "dkt_rank": "#%s in your class",
          "dkt_hw": "Homework: %s/%s handed in",
          "dkt_next": "%s more points to the next level",
          "dkt_hide": "Hide",
          "dkt_hidden": "Hidden. You can turn it back on in Settings › Grades.",
          "dkt_info":
              "From DKT (Digitális Kollaborációs Tér): your level and points for tasks done there, your place in your class, and how much homework you handed in. Only you see it.",
          "dkt_ok": "OK",
        },
        "hu-HU": {
          "dkt_level": "%s. szint · %s pont",
          "dkt_rank": "%s. vagy az osztályban",
          "dkt_hw": "Házik: %s/%s beadva",
          "dkt_next": "Még %s pont a következő szintig",
          "dkt_hide": "Elrejtés",
          "dkt_hidden":
              "Elrejtve. A Beállítások › Jegyek alatt visszakapcsolhatod.",
          "dkt_info":
              "A DKT-ból (Digitális Kollaborációs Tér) jön: a szinted és a pontjaid az ott elvégzett feladatokért, a helyezésed az osztályban, és hogy a házik közül mennyit adtál be. Csak te látod.",
          "dkt_ok": "Rendben",
        },
        "de-DE": {
          "dkt_level": "Stufe %s · %s Punkte",
          "dkt_rank": "Platz %s in deiner Klasse",
          "dkt_hw": "Hausaufgaben: %s/%s abgegeben",
          "dkt_next": "Noch %s Punkte bis zur nächsten Stufe",
          "dkt_hide": "Ausblenden",
          "dkt_hidden":
              "Ausgeblendet. Unter Einstellungen › Noten wieder einschaltbar.",
          "dkt_info":
              "Aus DKT (Digitális Kollaborációs Tér): deine Stufe und Punkte für die dort erledigten Aufgaben, dein Platz in der Klasse und wie viele Hausaufgaben du abgegeben hast. Nur du siehst das.",
          "dkt_ok": "OK",
        },
      };

  String get i18n => localize(this, _t);
  String fill(List<Object> params) => localizeFill(this, params);
}
