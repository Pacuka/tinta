import 'package:i18n_extension/i18n_extension.dart';

extension Localization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "sch_hide": "Hide",
          "sch_hidden": "Hidden. You can turn it back on in Settings › Grades.",
          "sch_title": "Scholarship next year: %s/month",
          "sch_none": "Scholarship next year: none for now",
          "sch_flat_sub":
              "In year 10 everyone still gets this. After that, your year-end average in year 10 counts.",
          "sch_keep": "If your year-end average stays at %s.",
          "sch_top": "This is the highest band!",
          "sch_next": "From a %s average: %s.",
          "sch_warn":
              "You have more than six unexcused lessons: no scholarship for the rest of this year.",
          "sch_dialog_title": "Vocational scholarship",
          "sch_intro":
              "Paid monthly in technikum and vocational schools. The amount depends on the average of your last year-end report, so your current grades decide next year's scholarship.",
          "sch_rules":
              "Technikum years 9–10: everyone gets %s a month. Vocational school year 9: %s. If you have no year-end grades from last year: %s.\n\nNot paid if you have more than six unexcused lessons (for the rest of the school year), if you have to repeat a year, or if you study in dual training with an employment contract (you get a salary there).\n\nThis is only an estimate: the year-end grade is given by your teacher, and the amounts are for %s and can change every year.",
          "sch_law": "The law",
          "sch_ok": "OK",
        },
        "hu-HU": {
          "sch_hide": "Elrejtés",
          "sch_hidden": "Elrejtve. A Beállítások › Jegyek alatt visszakapcsolhatod.",
          "sch_title": "Ösztöndíj jövőre: %s/hó",
          "sch_none": "Ösztöndíj jövőre: most nem járna",
          "sch_flat_sub":
              "10.-ben még mindenki ennyit kap. Utána a 10. év végi átlagod számít.",
          "sch_keep": "Ha az év végi átlagod %s marad.",
          "sch_top": "Ez a legmagasabb sáv!",
          "sch_next": "%s átlagtól: %s.",
          "sch_warn":
              "Hatnál több igazolatlan órád van: idén már nem jár ösztöndíj.",
          "sch_dialog_title": "Szakképzési ösztöndíj",
          "sch_intro":
              "Technikumban és szakképző iskolában havonta jár. Az összegét a tavalyi év végi bizonyítványod átlaga határozza meg, ezért a mostani jegyeid a jövő évi ösztöndíjat döntik el.",
          "sch_rules":
              "Technikum 9–10.: mindenki havi %s. Szakképző iskola 9.: %s. Ha nincs tavalyi év végi jegyed: %s.\n\nNem jár, ha hatnál több igazolatlan órád van (a tanév hátralévő részére), ha évet kell ismételned, vagy ha duális képzésben munkaszerződéssel tanulsz (ott fizetést kapsz).\n\nEz csak becslés: az év végi jegyet a tanár adja, és az összegek a %s tanévre szólnak, évente változhatnak.",
          "sch_law": "Jogszabály",
          "sch_ok": "Rendben",
        },
        "de-DE": {
          "sch_hide": "Ausblenden",
          "sch_hidden": "Ausgeblendet. Unter Einstellungen › Noten kannst du es wieder einschalten.",
          "sch_title": "Stipendium nächstes Jahr: %s/Monat",
          "sch_none": "Stipendium nächstes Jahr: derzeit keins",
          "sch_flat_sub":
              "In der 10. Klasse bekommen das noch alle. Danach zählt dein Jahresdurchschnitt der 10. Klasse.",
          "sch_keep": "Wenn dein Jahresdurchschnitt bei %s bleibt.",
          "sch_top": "Das ist die höchste Stufe!",
          "sch_next": "Ab einem Schnitt von %s: %s.",
          "sch_warn":
              "Du hast mehr als sechs unentschuldigte Stunden: dieses Jahr gibt es kein Stipendium mehr.",
          "sch_dialog_title": "Berufsausbildungsstipendium",
          "sch_intro":
              "Wird an Technika und Berufsschulen monatlich gezahlt. Die Höhe richtet sich nach dem Durchschnitt deines letzten Jahreszeugnisses, deine jetzigen Noten entscheiden also über das Stipendium im nächsten Jahr.",
          "sch_rules":
              "Technikum 9.–10. Klasse: alle bekommen %s im Monat. Berufsschule 9. Klasse: %s. Ohne Jahresnoten aus dem Vorjahr: %s.\n\nKein Anspruch bei mehr als sechs unentschuldigten Stunden (für den Rest des Schuljahres), bei Wiederholung eines Schuljahres oder bei dualer Ausbildung mit Arbeitsvertrag (dort gibt es Lohn).\n\nNur eine Schätzung: Die Jahresnote gibt die Lehrkraft, und die Beträge gelten für %s und können sich jährlich ändern.",
          "sch_law": "Gesetz",
          "sch_ok": "OK",
        },
      };

  String get i18n => localize(this, _t);
  String fill(List<Object> params) => localizeFill(this, params);
}
