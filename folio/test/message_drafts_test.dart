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
    await open()
        .put(a, MessageDraft(subject: 'Szia', text: 'Félbehagyott\nüzenet'));
    final got = await open().get(a);
    expect((got?.subject, got?.text), ('Szia', 'Félbehagyott\nüzenet'));
    expect(await open().get(b), isNull);
  });

  test('sent, emptied or signed out: nothing stays', () async {
    final d = open();
    await d.put(a, MessageDraft(subject: '', text: 'x'));
    await d.put(b, MessageDraft(subject: '', text: 'y'));
    await d.put('u12/new', MessageDraft(subject: '', text: 'másé'));
    await d.remove(a);
    expect(await d.get(a), isNull);
    await d.removeUser('u1');
    expect(await d.get(b), isNull);
    expect(await d.get('u12/new'), isNotNull);
    await d.put('u12/new', MessageDraft(subject: ' ', text: '  '));
    expect(dir.listSync(), isEmpty);
  });

  test('a broken file is no problem', () async {
    File('${dir.path}/message_drafts.json').writeAsStringSync('{"a":');
    expect(await open().get(a), isNull);
    await open().put(a, MessageDraft(subject: '', text: 'x'));
    expect((await open().get(a))?.text, 'x');
  });

  test('the list holds the own drafts with their recipient', () async {
    await open().put(a, MessageDraft(text: 'x', name: 'Nagy Anna', to: [3, 5]));
    await open().put('u2/new', MessageDraft(text: 'másé'));
    final d = open();
    var told = 0;
    d.addListener(() => told++);
    expect(d.of('u1'), isEmpty);
    await d.load();
    expect(told, 1);
    expect(d.of('u1').keys, [a]);
    expect(d.of('u1')[a]!.name, 'Nagy Anna');
    expect(d.of('u1')[a]!.to, [3, 5]);
  });

  test('only opening it keeps the date', () async {
    final d = open(), old = DateTime(2026, 12, 1);
    await d.put(a, MessageDraft(text: 'x', saved: old));
    await d.put(a, MessageDraft(text: 'x'));
    expect((await d.get(a))?.saved, old);
    await d.put(a, MessageDraft(text: 'xy'));
    expect((await d.get(a))?.saved, isNot(old));
  });

  test('a subject alone is a draft only in a new message', () async {
    final d = open();
    await d.put(a, MessageDraft(subject: 'Kérdés', text: ''));
    await d.put(b, MessageDraft(subject: 'Re: Műsor', text: ''));
    expect(d.of('u1').keys, [a]);
  });
}
