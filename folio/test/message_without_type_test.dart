import 'package:flutter_test/flutter_test.dart';
import 'package:folio_kreta_api/models/message.dart';

/// Saved messages are read back without a folder. One without "tipus" used to
/// throw, which hid every message until the app data was cleared.
void main() {
  Map message([Map? type]) => {
        'azonosito': 1,
        'isElolvasva': false,
        if (type != null) 'tipus': type,
        'uzenet': {
          'azonosito': 1,
          'kuldesDatum': '2026-12-22T07:00:00Z',
          'feladoNev': 'Kamu Tanár',
          'targy': 'Tárgy',
          'szoveg': 'Szöveg',
          'cimzettLista': [],
          'csatolmanyok': [],
        },
      };

  test('a saved message without a type counts as inbox', () {
    expect(Message.fromJson(message()).type, MessageType.inbox);
  });

  test('the type is still read when it is there', () {
    expect(Message.fromJson(message({'kod': 'ELKULDOTT'})).type,
        MessageType.sent);
  });

  test('number and text attachment ids both work', () {
    for (final id in [12, 'a1-b2']) {
      final m = message();
      m['uzenet']['csatolmanyok'] = [
        {'azonosito': id, 'fajlNev': 'lap.png'}
      ];
      final a = Message.fromJson(m).attachments.single;
      expect(a.downloadUrl, endsWith('/$id'));
    }
  });

  test('missing text and lists do not drop the message', () {
    final m = message();
    for (final k in ['szoveg', 'cimzettLista', 'csatolmanyok']) {
      m['uzenet'].remove(k);
    }
    expect(Message.fromJson(m).content, '');
  });
}
