/// Texts of the background notifications (new grade, timetable change...).
/// They are built outside the widget tree, often in a headless isolate where
/// the app's i18n locale is not set, so the language is passed in from the
/// settings instead ([notifLang], set at the start of every check).
library;

String notifLang = "hu";

const _texts = <String, Map<String, String>>{
  "en": {
    "grade_surprise": "New grade in %1 🎁",
    "grade_surprise_body": "Open Tinta to see what you got!",
    "substitution": "substitution",
    "grade": "New grade: %1 – %2",
    "exam": "New test: %1",
    "late": "Late: %1 min",
    "absence": "New absence",
    "note": "New note: %1",
    "message": "New message: %1",
    "hw_new": "New homework: %1",
    "hw_changed": "Homework changed: %1",
    "deadline": "Due: %1",
    "lesson_no": "lesson %1",
    "channel": "KRÉTA updates",
    "channel_desc": "New grades, messages, timetable changes",
    "more": "And %1 more",
    "more_body": "Open Tinta for the details.",
    "consult_new": "New consultation hour: %1",
    "consult_today": "Consultation hour today: %1",
    "cancelled": "Cancelled: %1",
    "substitute": "Substitute: %1 – %2",
    "room": "Room change: %1 – %2",
  },
  "hu": {
    "grade_surprise": "Új jegy jött: %1 🎁",
    "grade_surprise_body": "Nyisd meg a Tintát, és nézd meg, hányas lett!",
    "substitution": "helyettesítés",
    "grade": "Új jegy: %1 – %2",
    "exam": "Új számonkérés: %1",
    "late": "Késés: %1 perc",
    "absence": "Új hiányzás",
    "note": "Új feljegyzés: %1",
    "message": "Új üzenet: %1",
    "hw_new": "Új házi: %1",
    "hw_changed": "Módosult a házi: %1",
    "deadline": "Határidő: %1",
    "lesson_no": "%1. óra",
    "channel": "KRÉTA frissítések",
    "channel_desc": "Új jegyek, üzenetek, órarendváltozások",
    "more": "És még %1 újdonság",
    "more_body": "Nyisd meg a Tintát a részletekért.",
    "consult_new": "Új fogadóóra: %1",
    "consult_today": "Ma fogadóóra: %1",
    "cancelled": "Elmarad: %1",
    "substitute": "Helyettesítés: %1 – %2",
    "room": "Teremcsere: %1 – %2",
  },
  "de": {
    "grade_surprise": "Neue Note in %1 🎁",
    "grade_surprise_body": "Öffne Tinta und schau nach, was es ist!",
    "substitution": "Vertretung",
    "grade": "Neue Note: %1 – %2",
    "exam": "Neue Prüfung: %1",
    "late": "Verspätung: %1 Min.",
    "absence": "Neue Fehlstunde",
    "note": "Neuer Vermerk: %1",
    "message": "Neue Nachricht: %1",
    "hw_new": "Neue Hausaufgabe: %1",
    "hw_changed": "Hausaufgabe geändert: %1",
    "deadline": "Fällig: %1",
    "lesson_no": "%1. Stunde",
    "channel": "KRÉTA-Neuigkeiten",
    "channel_desc": "Neue Noten, Nachrichten, Stundenplanänderungen",
    "more": "Und noch %1 Neuigkeiten",
    "more_body": "Öffne Tinta für die Details.",
    "consult_new": "Neue Sprechstunde: %1",
    "consult_today": "Heute Sprechstunde: %1",
    "cancelled": "Fällt aus: %1",
    "substitute": "Vertretung: %1 – %2",
    "room": "Raumwechsel: %1 – %2",
  },
};

/// The language code from the settings ("hu", "en", "de"; anything else = hu).
String notifLangOf(String language) {
  final l = language.toLowerCase();
  if (l.startsWith("en")) return "en";
  if (l.startsWith("de")) return "de";
  return "hu";
}

/// [key] in the current [notifLang], with %1, %2 filled from [args].
String nt(String key, [List<Object?> args = const []]) {
  var s = _texts[notifLang]?[key] ?? _texts["hu"]![key] ?? key;
  for (var i = 0; i < args.length; i++) {
    s = s.replaceAll("%${i + 1}", "${args[i] ?? ''}");
  }
  return s;
}

/// Short date for a notification body: "dec. 13." / "Dec 13" / "13. Dez.".
String notifDatePattern() => switch (notifLang) {
      "en" => "MMM d",
      "de" => "d. MMM",
      _ => "MMM d.",
    };
