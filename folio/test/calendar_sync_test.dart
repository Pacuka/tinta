import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/calendar_sync.dart';
import 'package:folio_kreta_api/models/lesson.dart';

Lesson lesson({
  String subject = "matematika",
  String start = "2026-12-14T08:00:00Z",
  String end = "2026-12-14T08:45:00Z",
  String? status,
  String? substitute,
  String room = "104",
}) =>
    Lesson.fromJson({
      "Uid": "1",
      "Tantargy": {"Uid": subject == "" ? "" : "S-$subject", "Nev": subject},
      "KezdetIdopont": start,
      "VegIdopont": end,
      "TeremNeve": room,
      "TanarNeve": "Kovács Anna",
      "Oraszam": 1,
      if (status != null) "Allapot": {"Uid": "1", "Nev": status},
      if (substitute != null) "HelyettesTanarNeve": substitute,
    });

void main() {
  test('a normal lesson becomes one calendar entry', () {
    final e = calendarLessons([lesson()]).single;
    expect(e.title, "Matematika");
    expect(e.location, "104");
    expect(e.description, contains("Kovács Anna"));
  });

  test('cancelled lessons and empty slots are left out', () {
    expect(calendarLessons([lesson(status: "Elmaradt")]), isEmpty);
    expect(calendarLessons([lesson(subject: "")]), isEmpty);
  });

  test('substitute teacher is shown', () {
    final e = calendarLessons([lesson(substitute: "Nagy Béla")]).single;
    expect(e.description, contains("Nagy Béla"));
    expect(e.description, contains("helyettesítés"));
  });

  test('the same lesson twice is one entry; changes give a new key', () {
    expect(calendarLessons([lesson(), lesson()]), hasLength(1));
    expect(calendarLessons([lesson()]).single.key,
        isNot(calendarLessons([lesson(room: "205")]).single.key));
  });

  group('pickCalendarId (reinstall must not make a 2nd calendar)', () {
    const name = "Tinta órarend";
    final cals = [
      (id: "1", name: "Personal", readOnly: false),
      (id: "7", name: name, readOnly: true),
      (id: "9", name: name, readOnly: false),
    ];
    test('saved id that still exists wins', () {
      expect(pickCalendarId(cals, saved: "1", name: name), "1");
    });
    test('no saved id (reinstall): reuse the writable Tinta calendar', () {
      expect(pickCalendarId(cals, saved: "", name: name), "9");
    });
    test('saved id gone: reuse by name', () {
      expect(pickCalendarId(cals, saved: "42", name: name), "9");
    });
    test('nothing found: create', () {
      expect(
          pickCalendarId([(id: "1", name: "Personal", readOnly: false)],
              saved: "", name: name),
          isNull);
    });
  });
}
