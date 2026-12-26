import 'package:folio/helpers/rounding_limits.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/models/user.dart';
import 'package:folio/models/subject_extras.dart';
import 'package:folio_kreta_api/client/api.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_kreta_api/demo/demo_data.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/models/week.dart';
import 'package:flutter/foundation.dart';
import 'package:folio_kreta_api/models/parse_each.dart';

class TimetableProvider with ChangeNotifier {
  // Every lesson from KRÉTA (this is what gets stored).
  Map<Week, List<Lesson>> _all = {};
  // What the app shows: [_all] without the lessons the user hid.
  Map<Week, List<Lesson>> _visible = {};

  /// The lessons to show, without the hidden ones. Setting it replaces
  /// every lesson (hidden ones come back after [convertBySettings]).
  Map<Week, List<Lesson>> get lessons => _visible;
  set lessons(Map<Week, List<Lesson>> value) {
    _all = value;
    _visible = value;
  }

  /// The lessons of [week] the user hid.
  List<Lesson> hiddenInWeek(Week week) =>
      (_all[week] ?? []).where((l) => l.hidden).toList();

  /// Saved "hide every week" rules of the account: key -> label.
  Map<String, String> hiddenRules = {};

  /// Hides [lesson] on every week ([label] is shown in the list).
  Future<void> hideLesson(Lesson lesson, String label) async {
    hiddenRules = {...hiddenRules, SubjectExtras.hiddenKey(lesson): label};
    await _storeHidden();
  }

  /// Shows a hidden lesson again ([key] from [hiddenRules]).
  Future<void> unhideLesson(String key) async {
    hiddenRules = {...hiddenRules}..remove(key);
    await _storeHidden();
  }

  Future<void> _storeHidden() async {
    final id = _user.id;
    if (id == null) return;
    await _database.userStore.ensureUserData(id);
    await _database.userStore
        .storeSubjectExtra("hidden_lessons", hiddenRules, userId: id);
    await convertBySettings();
  }
  String? _activeUserId;
  late final UserProvider _user;
  late final DatabaseProvider _database;
  late final KretaClient _kreta;

  /// Called with every lesson after the timetable changed (phone calendar).
  final void Function(Iterable<Lesson> lessons)? onLessonsChanged;

  TimetableProvider({
    required UserProvider user,
    required DatabaseProvider database,
    required KretaClient kreta,
    this.onLessonsChanged,
  })  : _user = user,
        _database = database,
        _kreta = kreta {
    _user.addListener(_onUserChanged);
    restoreUser();
  }

  @override
  void dispose() {
    _user.removeListener(_onUserChanged);
    super.dispose();
  }

  void _onUserChanged() {
    final userId = _user.id;
    if (userId == _activeUserId) return;

    _activeUserId = userId;
    lessons = {};
    notifyListeners();
    restoreUser();
  }

  Future<void> restoreUser() async {
    String? userId = _user.id;
    _activeUserId = userId;

    // Load lessons from the database
    if (userId != null) {
      var dbLessons = await _database.userQuery.getLessons(userId: userId);
      lessons = dbLessons;
      await convertBySettings();
    } else {
      lessons = {};
      notifyListeners();
    }
  }

  // for renamed subjects
  Future<void> convertBySettings() async {
    Map<String, String> renamedSubjects =
        (await _database.query.getSettings(_database)).renamedSubjectsEnabled
            ? await _database.userQuery.renamedSubjects(userId: _user.id!)
            : {};
    Map<String, String> renamedTeachers =
        (await _database.query.getSettings(_database)).renamedTeachersEnabled
            ? await _database.userQuery.renamedTeachers(userId: _user.id!)
            : {};

    // tantárgyankénti kerekítés; ami nincs benne, a globálisat követi
    Map<String, RoundingLimits> customRoundings =
        await _database.userQuery.getRoundings(userId: _user.user!.id);

    final extras = await _database.userQuery.subjectExtras(
        userId: _user.id!);
    hiddenRules = extras.hiddenLessons;
    for (Lesson lesson in _all.values.expand((e) => e)) {
      extras.applyToLesson(lesson);
      lesson.subject.renamedTo = renamedSubjects.isNotEmpty
          ? renamedSubjects[lesson.subject.id]
          : null;
      lesson.teacher.renamedTo = renamedTeachers.isNotEmpty
          ? renamedTeachers[lesson.teacher.id]
          : null;
      lesson.substituteTeacher?.renamedTo =
          renamedTeachers[lesson.substituteTeacher?.id];

      lesson.subject.customRounding = customRoundings[lesson.subject.id];
    }

    _visible = {
      for (final e in _all.entries)
        e.key: e.value.where((l) => !l.hidden).toList(),
    };

    notifyListeners();
    onLessonsChanged?.call(lessons.values.expand((e) => e).toList());
  }

  List<Lesson>? getWeek(Week week) => lessons[week];

  // Fetches Lessons from the Kreta API then stores them in the database
  Future<void> fetch({Week? week}) async {
    if (week == null) return;

    if (_activeUserId != _user.id) {
      _activeUserId = _user.id;
      await restoreUser();
    }

    User? user = _user.user;
    if (user == null) throw "Cannot fetch Lessons for User null";

    if (DemoData.isDemo(user.id)) {
      lessons = DemoData.timetable;
      notifyListeners();
      return;
    }

    String iss = user.instituteCode;

    List? lessonsJson;
    try {
      lessonsJson = await _kreta
          .getAPI(KretaAPI.timetable(iss, start: week.start, end: week.end));
    } catch (e) {
      lessonsJson = null;
    }

    if (lessonsJson == null) {
      if (kDebugMode) print('Cannot fetch Lessons for User ${user.id}');

      return;
      // throw "Cannot fetch Lessons for User ${user.id}";
    } else {
      List<Lesson> lessonsList =
          parseEach(lessonsJson, Lesson.fromJson, what: "lesson");

      _all[week] = lessonsList;

      await store();
      await convertBySettings();
    }
  }

  // Stores Lessons in the database
  Future<void> store() async {
    User? user = _user.user;
    if (user == null) throw "Cannot store Lessons for User null";
    String userId = user.id;

    // -TODO: clear indexes with weeks outside of the current school year
    await _database.userStore.storeLessons(_all, userId: userId);
  }

  // Future<void> setLessonCount(SubjectLessonCount lessonCount, {bool store = true}) async {
  //   _subjectLessonCount = lessonCount;

  //   if (store) {
  //     User? user = Provider.of<UserProvider>(_context, listen: false).user;
  //     if (user == null) throw "Cannot store Lesson Count for User null";
  //     String userId = user.id;

  //     await Provider.of<DatabaseProvider>(_context, listen: false).userStore.storeSubjectLessonCount(lessonCount, userId: userId);
  //   }

  //   notifyListeners();
  // }
}
