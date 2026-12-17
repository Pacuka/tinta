import 'package:flutter/foundation.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/user_provider.dart';

typedef DoneLoader = Future<Map<String, bool>> Function(String userId);
typedef DoneSaver = Future<void> Function(
    Map<String, bool> items, String userId);

/// Which homework the user marked as done (user_data.todo_items,
/// homeworkId -> bool). One shared copy, so ticking it in the notebook
/// shows up on the home page at once and the other way round.
class HomeworkDoneProvider with ChangeNotifier {
  HomeworkDoneProvider({
    required UserProvider user,
    required DoneLoader load,
    required DoneSaver save,
  })  : _user = user,
        _load = load,
        _save = save {
    _user.addListener(_onUserChanged);
    _onUserChanged();
  }

  factory HomeworkDoneProvider.fromDatabase({
    required UserProvider user,
    required DatabaseProvider database,
  }) =>
      HomeworkDoneProvider(
        user: user,
        load: (id) => database.userQuery.toDoItems(userId: id),
        save: (items, id) => database.userStore.storeToDoItem(items, userId: id),
      );

  final UserProvider _user;
  final DoneLoader _load;
  final DoneSaver _save;

  String? _userId;
  Map<String, bool> _items = {};
  Future<void> _loading = Future.value();
  Future<void> _saving = Future.value();

  bool isDone(String homeworkId) => _items[homeworkId] ?? false;

  /// Loads the done map of the account now selected.
  void _onUserChanged() {
    final id = _user.id;
    if (id == _userId) return;
    _userId = id;
    _items = {};
    notifyListeners();
    if (id == null) return;
    _loading = _load(id).then((items) {
      // Another account was picked while this one was loading.
      if (_userId != id) return;
      // Ticks made before the load finished win over the stored values.
      _items = {...items, ..._items};
      notifyListeners();
    }).catchError((_) {});
  }

  Future<void> setDone(String homeworkId, bool done) async {
    final id = _userId;
    if (id == null) return;
    await _loading;
    if (_userId != id) return;
    _items[homeworkId] = done;
    notifyListeners();
    final snapshot = Map<String, bool>.of(_items);
    // One write at a time, in order, so an older map never lands last.
    _saving = _saving.then((_) => _save(snapshot, id)).catchError((_) {});
    await _saving;
  }

  @override
  void dispose() {
    _user.removeListener(_onUserChanged);
    super.dispose();
  }
}
