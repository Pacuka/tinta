import 'package:i18n_extension/i18n_extension.dart';

extension OnboardingLocalization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "ob_skip": "Skip",
          "ob_next": "Next",
          "ob_start": "Let's go",
          "ob_welcome_title": "Welcome to Tinta",
          "ob_welcome_body":
              "Grades, timetable, homework and messages from KRÉTA in one place. No ads, no tracking.",
          "ob_timetable_title": "Your timetable, your way",
          "ob_timetable_body":
              "Switch to the compact view, hide a lesson with a long press, and send the timetable to your phone's calendar.",
          "ob_grades_title": "See where you stand",
          "ob_grades_body":
              "A graph for every subject, with the class average month by month when your school's DKT has it. The calculator shows what a new grade would do.",
          "ob_scholarship_title": "Scholarship estimate",
          "ob_scholarship_body":
              "At a technikum or vocational school, Tinta can estimate on the Grades page how much scholarship your average would bring.",
          "ob_scholarship_switch": "Show scholarship",
          "ob_scholarship_later": "You can change this later in Settings.",
          "ob_yours_title": "Make it yours",
          "ob_yours_body":
              "Themes, a glass effect for any of them, and your own Több menu. Share your theme as a code, and save your settings to a file.",
          "onboarding_again": "Tinta tour",
          "onboarding_again_sub": "What Tinta can do, in five pages",
        },
        "hu-HU": {
          "ob_skip": "Átugrás",
          "ob_next": "Tovább",
          "ob_start": "Kezdjük",
          "ob_welcome_title": "Üdv a Tintában!",
          "ob_welcome_body":
              "Jegyek, órarend, házi feladat és üzenetek a KRÉTA-ból, egy helyen. Reklám és követés nélkül.",
          "ob_timetable_title": "Az órarended, ahogy neked tetszik",
          "ob_timetable_body":
              "Válts tömör nézetre, rejts el egy órát hosszú nyomással, és küldd át az órarendet a telefonod naptárába.",
          "ob_grades_title": "Lásd, hol tartasz",
          "ob_grades_body":
              "Minden tárgyhoz grafikon, rajta az osztályátlag hónapról hónapra, ha az iskolád DKT-jában megvan. A kalkulátor megmutatja, mit tenne egy új jegy.",
          "ob_scholarship_title": "Ösztöndíj-becslés",
          "ob_scholarship_body":
              "Ha technikumba vagy szakképzőbe jársz, a Tinta a Jegyek oldalon megbecsüli, mennyi ösztöndíjat hozna az átlagod.",
          "ob_scholarship_switch": "Ösztöndíj mutatása",
          "ob_scholarship_later": "Ezt később a Beállításokban is átállíthatod.",
          "ob_yours_title": "Legyen a tiéd",
          "ob_yours_body":
              "Témák, üveghatás bármelyikhez, és saját Több menü. A témádat kódként megoszthatod, a beállításaidat fájlba mentheted.",
          "onboarding_again": "Ismerkedés a Tintával",
          "onboarding_again_sub": "Mit tud a Tinta, öt lapon",
        },
        "de-DE": {
          "ob_skip": "Überspringen",
          "ob_next": "Weiter",
          "ob_start": "Los geht's",
          "ob_welcome_title": "Willkommen bei Tinta",
          "ob_welcome_body":
              "Noten, Stundenplan, Hausaufgaben und Nachrichten aus KRÉTA an einem Ort. Ohne Werbung, ohne Tracking.",
          "ob_timetable_title": "Dein Stundenplan, wie du ihn willst",
          "ob_timetable_body":
              "Wechsle zur kompakten Ansicht, blende eine Stunde mit langem Drücken aus und schick den Stundenplan in den Kalender deines Handys.",
          "ob_grades_title": "Sieh, wo du stehst",
          "ob_grades_body":
              "Für jedes Fach ein Diagramm, mit dem Klassendurchschnitt Monat für Monat, wenn das DKT deiner Schule ihn hat. Der Rechner zeigt, was eine neue Note bewirken würde.",
          "ob_scholarship_title": "Stipendium schätzen",
          "ob_scholarship_body":
              "An einem Technikum oder einer Berufsschule schätzt Tinta auf der Notenseite, wie viel Stipendium dein Durchschnitt bringen würde.",
          "ob_scholarship_switch": "Stipendium anzeigen",
          "ob_scholarship_later":
              "Du kannst das später in den Einstellungen ändern.",
          "ob_yours_title": "Mach es zu deinem",
          "ob_yours_body":
              "Designs, ein Glaseffekt für jedes davon und dein eigenes Több-Menü. Teile dein Design als Code und sichere deine Einstellungen in einer Datei.",
          "onboarding_again": "Tinta kennenlernen",
          "onboarding_again_sub": "Was Tinta kann, auf fünf Seiten",
        },
      };

  String get obI18n => localize(this, _t);
}
