import 'package:i18n_extension/i18n_extension.dart';

extension Localization on String {
  static final _t = Translations.byLocale("hu-HU") +
      {
        "en-US": {
          "timetable": "Timetable",
          "empty": "No school this week!",
          "week": "Week",
          "error": "Failed to fetch timetable!",
          "empty_timetable": "Timetable is empty!",
          "break": "Break",
          "break_minutes": "min break",
          "full_screen_timetable": "Full Screen Timetable",
          "hidden_lessons": "Hidden lessons",
          "hidden_lessons_desc": "Hidden every week. A lesson with an announced test shows up anyway. To hide one, long press it in the timetable.",
          "hidden_lessons_empty": "No hidden lessons. Long press a lesson in the timetable to hide it.",
          "show_again": "Show again",
          "show_breaks": "Show Breaks",
          "compact_timetable": "Compact timetable",
          "show_exams_homework": "Exams and Homework",
        },
        "hu-HU": {
          "timetable": "Órarend",
          "empty": "Ezen a héten nincs iskola.",
          "week": "hét",
          "error": "Nem sikerült lekérni az órarendet!",
          "empty_timetable": "Az órarend üres!",
          "break": "Szünet",
          "break_minutes": "perc szünet",
          "full_screen_timetable": "Teljes képernyős órarend",
          "hidden_lessons": "Rejtett órák",
          "hidden_lessons_desc": "Minden héten rejtve maradnak. Ha dolgozatot jelentettek be rájuk, mégis megjelennek. Új órát hosszú nyomással rejthetsz el az órarendben.",
          "hidden_lessons_empty": "Nincs rejtett óra. Az órarendben nyomd hosszan az órát, és el tudod rejteni.",
          "show_again": "Visszahozás",
          "show_breaks": "Szünetek megjelenítése",
          "compact_timetable": "Tömör órarend",
          "show_exams_homework": "Dolgozatok és házik",
        },
        "de-DE": {
          "timetable": "Zeitplan",
          "empty": "Keine Schule diese Woche.",
          "week": "Woche",
          "error": "Der Fahrplan konnte nicht abgerufen werden!",
          "empty_timetable": "Der Zeitplan ist blank!",
          "break": "Pause",
          "break_minutes": "Min. Pause",
          "full_screen_timetable": "Vollbildfahrplan",
          "hidden_lessons": "Ausgeblendete Stunden",
          "hidden_lessons_desc": "Jede Woche ausgeblendet. Ist eine Prüfung angekündigt, erscheint die Stunde trotzdem. Zum Ausblenden eine Stunde im Stundenplan gedrückt halten.",
          "hidden_lessons_empty": "Keine ausgeblendeten Stunden. Halte eine Stunde im Stundenplan gedrückt, um sie auszublenden.",
          "show_again": "Wieder anzeigen",
          "show_breaks": "Pausen anzeigen",
          "compact_timetable": "Kompakter Stundenplan",
          "show_exams_homework": "Referate und Hausaufgaben",
        },
      };

  String get i18n => localize(this, _t);
  String fill(List<Object> params) => localizeFill(this, params);
  String plural(int value) => localizePlural(value, this, _t);
  String version(Object modifier) => localizeVersion(modifier, this, _t);
}

