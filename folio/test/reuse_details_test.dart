import 'package:flutter_test/flutter_test.dart';
import 'package:folio_kreta_api/models/homework.dart';
import 'package:folio_kreta_api/models/message.dart';

final _now = DateTime(2026, 12, 22, 12);

Map _hw({String text = "Olvasd el.", String due = "2026-12-20T00:00:00Z"}) =>
    {"Uid": "H1", "Szoveg": text, "HataridoDatuma": due};

Map _detail({bool read = false}) => {
      "azonosito": 5,
      "isElolvasva": read,
      "isToroltElem": false,
      "tipus": {"kod": "BEERKEZETT"},
      "uzenet": {
        "azonosito": 50,
        "szoveg": "Szia!",
        "targy": "Tárgy",
        "cimzettLista": [],
        "csatolmanyok": [],
      },
    };

void main() {
  group('homework detail', () {
    test('past and unchanged: the saved copy is enough', () {
      expect(Homework.savedIsCurrent(_hw(), _hw(), now: _now), isTrue);
    });

    test('never seen: download', () {
      expect(Homework.savedIsCurrent(null, _hw(), now: _now), isFalse);
    });

    test('changed text or deadline: download', () {
      expect(Homework.savedIsCurrent(_hw(), _hw(text: "Más."), now: _now),
          isFalse);
      expect(
          Homework.savedIsCurrent(_hw(), _hw(due: "2026-12-19T00:00:00Z"),
              now: _now),
          isFalse);
    });

    test('due today or later: always download (new attachment)', () {
      for (final due in ["2026-12-22T00:00:00Z", "2027-01-08T00:00:00Z"]) {
        expect(
            Homework.savedIsCurrent(_hw(due: due), _hw(due: due), now: _now),
            isFalse);
      }
    });

    test('the list says too little to compare: download', () {
      expect(Homework.savedIsCurrent(_hw(), {"Uid": "H1"}, now: _now), isFalse);
      expect(Homework.savedIsCurrent(_hw(), _hw(text: ""), now: _now), isFalse);
    });
  });

  group('message detail', () {
    Message saved({MessageType type = MessageType.inbox}) =>
        Message.fromJson(_detail(), forceType: type);

    test('a known message is not downloaded again, its read state follows', () {
      final json = Message.reuseDetail(
          saved(), {"azonosito": 5, "isElolvasva": true}, MessageType.inbox);
      expect(Message.fromJson(json!).seen, isTrue);
      expect(Message.fromJson(json).content, "Szia!");
    });

    test('unknown message: download', () {
      expect(Message.reuseDetail(null, {"azonosito": 5}, MessageType.inbox),
          isNull);
    });

    test('moved to another folder: download', () {
      expect(Message.reuseDetail(saved(), {"azonosito": 5}, MessageType.trash),
          isNull);
    });
  });
}
