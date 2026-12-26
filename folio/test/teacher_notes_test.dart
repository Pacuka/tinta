import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/update_notifier.dart';

Map _note(String id, {String? title = 'Dicséret'}) => {
      'Uid': id,
      'Cim': title,
      'Tartalom': 'titkos szöveg',
      'KeszitoTanarNeve': 'Nagy Anna',
      'Tipus': {'Uid': '1', 'Leiras': 'Elektronikus üzenet'},
    };

void main() {
  final now = DateTime(2027, 1, 5, 10);
  late NotifyState state;
  setUp(() => state = NotifyState.empty(File('unused')));

  test('old notes are only learnt, a new one is told once', () {
    expect(teacherNotes([_note('1')], state, now, enabled: true), isEmpty);
    final got =
        teacherNotes([_note('1'), _note('2')], state, now, enabled: true);
    expect(got, [('Új feljegyzés: Dicséret', 'Nagy Anna', '2')]);
    expect(teacherNotes([_note('2')], state, now, enabled: true), isEmpty);
  });

  test('the text is never in the notification', () {
    teacherNotes([], state, now, enabled: true);
    final got = teacherNotes([_note('1', title: null)], state, now,
        enabled: true);
    expect(got.single.$1, 'Új feljegyzés: Elektronikus üzenet');
    expect('$got', isNot(contains('titkos')));
  });

  test('switched off, it still learns', () {
    teacherNotes([], state, now, enabled: true);
    expect(teacherNotes([_note('1')], state, now, enabled: false), isEmpty);
    expect(teacherNotes([_note('1')], state, now, enabled: true), isEmpty);
  });

  test('asked for once an hour', () {
    expect(state.noteCheckDue(now), isTrue);
    teacherNotes([], state, now, enabled: true);
    expect(state.noteCheckDue(now.add(const Duration(minutes: 15))), isFalse);
    expect(state.noteCheckDue(now.add(const Duration(minutes: 60))), isTrue);
  });
}
