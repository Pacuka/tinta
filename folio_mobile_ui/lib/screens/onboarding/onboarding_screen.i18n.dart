import 'package:i18n_extension/i18n_extension.dart';

extension OnboardingLocalization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "ob_skip": "Skip",
          "ob_next": "Next",
          "ob_start": "Let's go",
          "tour_try": "Look around without logging in",
          "tour_login": "Log in",
          "tour_back": "Back",
          "tour_ask_title": "Quick tour?",
          "tour_ask_body": "Shall I show you in five short steps what Tinta can do? You can find it later under Settings › About.",
          "tour_ask_yes": "Show me",
          "tour_ask_no": "Not now",
          "tour_home_title": "Everything new, in one place",
          "tour_home_body":
              "The home page collects your latest grades, tests, homework and messages from KRÉTA. No ads, no tracking.",
          "tour_grades_title": "See where you stand",
          "tour_grades_body":
              "Your average in every subject, with the class and year average below it. Open a subject for its graph: the dashed line follows the class month by month.",
          "ob_scholarship_title": "Scholarship estimate",
          "ob_scholarship_body":
              "At a technikum or vocational school, Tinta can estimate here how much scholarship your average would bring.",
          "ob_scholarship_switch": "Show scholarship",
          "tour_timetable_title": "Your timetable, your way",
          "tour_timetable_body":
              "Long-press a lesson to hide it every week. In the menu: compact view, and sending the timetable to your phone's calendar.",
          "tour_yours_title": "Make it yours",
          "tour_yours_body":
              "Settings › Appearance: themes, a glass effect for any of them, your own Több menu and theme sharing as a code. Settings › Other: save your settings to a file.",
          "onboarding_again": "Tinta tour",
          "onboarding_again_sub": "A short walk through the app",
        },
        "hu-HU": {
          "ob_skip": "Átugrás",
          "ob_next": "Tovább",
          "ob_start": "Kezdjük",
          "tour_try": "Nézd meg bejelentkezés nélkül",
          "tour_login": "Bejelentkezem",
          "tour_back": "Vissza",
          "tour_ask_title": "Körbevezesselek?",
          "tour_ask_body": "Öt rövid lépésben megmutatom, mit tud a Tinta. Később a Beállítások › Névjegy alatt is megtalálod.",
          "tour_ask_yes": "Mutasd",
          "tour_ask_no": "Most nem",
          "tour_home_title": "Minden újdonság egy helyen",
          "tour_home_body":
              "A kezdőlapon ott vannak a legfrissebb jegyeid, dolgozataid, házijaid és üzeneteid a KRÉTA-ból. Reklám és követés nélkül.",
          "tour_grades_title": "Lásd, hol tartasz",
          "tour_grades_body":
              "Minden tárgynál az átlagod, alatta az osztály- és az évfolyamátlag. Egy tárgyat megnyitva grafikont is látsz: a szaggatott vonal hónapról hónapra követi az osztályátlagot.",
          "ob_scholarship_title": "Ösztöndíj-becslés",
          "ob_scholarship_body":
              "Ha technikumba vagy szakképzőbe jársz, a Tinta itt megbecsüli, mennyi ösztöndíjat hozna az átlagod.",
          "ob_scholarship_switch": "Ösztöndíj mutatása",
          "tour_timetable_title": "Az órarended, ahogy neked tetszik",
          "tour_timetable_body":
              "Egy órát hosszan nyomva minden hétre elrejthetsz. A ••• menüben tömör nézetre válthatsz, és az órarendet a telefonod naptárába is átküldheted.",
          "tour_yours_title": "Legyen a tiéd",
          "tour_yours_body":
              "A Beállítások › Megjelenés alatt témát választhatsz, bármelyikhez kérhetsz üveghatást, és a témádat kódként is megoszthatod. A Beállítások › Egyéb alatt fájlba mentheted a beállításaidat.",
          "onboarding_again": "Ismerkedés a Tintával",
          "onboarding_again_sub": "Rövid séta az appban",
        },
        "de-DE": {
          "ob_skip": "Überspringen",
          "ob_next": "Weiter",
          "ob_start": "Los geht's",
          "tour_try": "Ohne Anmeldung umsehen",
          "tour_login": "Anmelden",
          "tour_back": "Zurück",
          "tour_ask_title": "Kurzer Rundgang?",
          "tour_ask_body": "Soll ich dir in fünf kurzen Schritten zeigen, was Tinta kann? Du findest ihn später unter Einstellungen › Informationen.",
          "tour_ask_yes": "Zeig mal",
          "tour_ask_no": "Jetzt nicht",
          "tour_home_title": "Alles Neue an einem Ort",
          "tour_home_body":
              "Die Startseite sammelt deine neuesten Noten, Prüfungen, Hausaufgaben und Nachrichten aus KRÉTA. Ohne Werbung, ohne Tracking.",
          "tour_grades_title": "Sieh, wo du stehst",
          "tour_grades_body":
              "Dein Durchschnitt in jedem Fach, darunter der Klassen- und Jahrgangsdurchschnitt. Öffne ein Fach für sein Diagramm: die gestrichelte Linie folgt der Klasse Monat für Monat.",
          "ob_scholarship_title": "Stipendium schätzen",
          "ob_scholarship_body":
              "An einem Technikum oder einer Berufsschule schätzt Tinta hier, wie viel Stipendium dein Durchschnitt bringen würde.",
          "ob_scholarship_switch": "Stipendium anzeigen",
          "tour_timetable_title": "Dein Stundenplan, wie du ihn willst",
          "tour_timetable_body":
              "Halte eine Stunde gedrückt, um sie jede Woche auszublenden. Im Menü: kompakte Ansicht und den Stundenplan in den Kalender deines Handys schicken.",
          "tour_yours_title": "Mach es zu deinem",
          "tour_yours_body":
              "Einstellungen › Erscheinungsbild: Designs, ein Glaseffekt für jedes davon, dein eigenes Több-Menü und Design teilen als Code. Einstellungen › Sonstiges: Einstellungen in einer Datei sichern.",
          "onboarding_again": "Tinta kennenlernen",
          "onboarding_again_sub": "Ein kurzer Rundgang durch die App",
        },
      };

  String get obI18n => localize(this, _t);
}
