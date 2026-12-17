import 'package:flutter_test/flutter_test.dart';
import 'package:folio/api/providers/homework_done_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/models/settings.dart';

class _FakeUser extends UserProvider {
  _FakeUser() : super(settings: SettingsProvider.defaultSettings());
  String? current;
  @override
  String? get id => current;
  void pick(String id) {
    current = id;
    refresh();
  }
}

void main() {
  test('loads per account, keeps both sides, switches account', () async {
    final db = <String, Map<String, bool>>{
      'a': {'hw1': true},
      'b': {'hw9': true},
    };
    final user = _FakeUser();
    final done = HomeworkDoneProvider(
      user: user,
      load: (id) async => Map.of(db[id] ?? {}),
      save: (items, id) async => db[id] = Map.of(items),
    );

    user.pick('a');
    await pumpEventQueue();
    expect(done.isDone('hw1'), isTrue);

    // Notebook ticks hw2, home page ticks hw3 at once: neither is lost.
    await Future.wait([done.setDone('hw2', true), done.setDone('hw3', true)]);
    expect(db['a'], {'hw1': true, 'hw2': true, 'hw3': true});

    user.pick('b');
    await pumpEventQueue();
    expect(done.isDone('hw1'), isFalse);
    expect(done.isDone('hw9'), isTrue);
    expect(db['a']!['hw2'], isTrue);
  });
}
