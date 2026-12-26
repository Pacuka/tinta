import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/message_drafts.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('drafts'));
  tearDown(() => dir.deleteSync(recursive: true));
  MessageDrafts open() => MessageDrafts(() async => dir);
  final a = MessageDrafts.key('u1', null), b = MessageDrafts.key('u1', '7');

  test('a draft is there after the app was closed', () async {
    await open().put(a, (subject: 'Szia', text: 'Félbehagyott\nüzenet'));
    expect(await open().get(a), (subject: 'Szia', text: 'Félbehagyott\nüzenet'));
    expect(await open().get(b), isNull);
  });

  test('sent, emptied or signed out: nothing stays', () async {
    final d = open();
    await d.put(a, (subject: '', text: 'x'));
    await d.put(b, (subject: '', text: 'y'));
    await d.put('u12/new', (subject: '', text: 'másé'));
    await d.remove(a);
    expect(await d.get(a), isNull);
    await d.removeUser('u1');
    expect(await d.get(b), isNull);
    expect(await d.get('u12/new'), isNotNull);
    await d.put('u12/new', (subject: 'tárgy', text: '  '));
    expect(dir.listSync(), isEmpty);
  });

  test('a broken file is no problem', () async {
    File('${dir.path}/message_drafts.json').writeAsStringSync('{"a":');
    expect(await open().get(a), isNull);
    await open().put(a, (subject: '', text: 'x'));
    expect((await open().get(a))?.text, 'x');
  });
}
