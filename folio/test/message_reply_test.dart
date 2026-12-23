import 'package:flutter_test/flutter_test.dart';
import 'package:folio_kreta_api/models/message.dart';
import 'package:folio_kreta_api/providers/message_provider.dart';

void main() {
  final received = Message.fromJson({
    "azonosito": 900, // mailbox item
    "tipus": {"kod": "BEERKEZETT"},
    "uzenet": {"azonosito": 42, "feladoNev": "Nagy Anna", "targy": "Műsor"},
  });
  final teacher = SendRecipient(
    id: 7,
    kretaId: 7,
    name: "Nagy Anna",
    type: SendRecipientType(
        id: 9,
        code: "TANAR",
        description: "Tanár",
        name: "Tanár",
        shortName: "Tanár"),
  );

  test('a reply names the answered message, not a recipient', () {
    expect(messageTarget(const [], received),
        {"cimzettLista": [], "elozoUzenetAzonosito": 42});
  });

  test('a new message goes to its recipients', () {
    final target = messageTarget([teacher], null);
    expect((target["cimzettLista"] as List).single["kretaAzonosito"], 7);
    expect(target.containsKey("elozoUzenetAzonosito"), isFalse);
  });

  test('reply subject: a single Re:, at most 100 characters', () {
    expect(replySubject("Műsor"), "Re: Műsor");
    expect(replySubject("RE: Műsor"), "RE: Műsor");
    expect(replySubject("a" * 100), hasLength(100));
  });
}
