import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/helpers/average_helper.dart';
import 'package:folio/helpers/grade_streak.dart';
import 'package:folio/helpers/notification_helper.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/models/user.dart';
import 'package:folio_kreta_api/client/api.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_kreta_api/demo/demo_data.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/models/dkt_subject_average.dart';
import 'package:folio_kreta_api/models/group_average.dart';
import 'package:folio_kreta_api/models/subject_average.dart';
import 'package:folio_kreta_api/providers/grade_provider.i18n.dart';
import 'package:flutter/material.dart';
import 'package:folio_kreta_api/models/parse_each.dart';

class GradeProvider with ChangeNotifier {
  // Private
  late List<Grade> _grades;
  late DateTime _lastSeen;
  late String _groups;
  List<GroupAverage> _groupAvg = [];
  List<SubjectAverage> _subjectAvg = [];
  List<DktSubjectAverage> _dktAvg = [];
  List<DktMonthlyAverage> _dktMonthly = [];
  Map<String, double> _customRoundings = {};
  GradeStreak _streak = GradeStreak.none;
  late final SettingsProvider _settings;
  late final UserProvider _user;
  late final DatabaseProvider _database;
  late final KretaClient _kreta;

  // Public
  List<Grade> get grades => _grades;

  /// Grows whenever [grades] (or something on them) changes. The provider
  /// also notifies for averages and DKT data, which do not touch the grade
  /// list: the home page only rebuilds its grade tiles when this grew.
  int get gradesVersion => _gradesVersion;
  int _gradesVersion = 0;
  DateTime get lastSeenDate =>
      _settings.gradeOpeningFun ? _lastSeen : DateTime(3000);
  String get groups => _groups;
  List<GroupAverage> get groupAverages => _groupAvg;
  List<SubjectAverage> get subjectAverages => _subjectAvg;

  /// Az ötösök sorozata (hány ötös egymás után, hány napon át).
  GradeStreak get streak => _streak;

  /// A tárgy saját kerekítése tizedekben (5.1 = 0,51), null: a globális
  /// beállítást követi.
  double? customRoundingOf(String subjectId) => _customRoundings[subjectId];

  /// Class/year averages from DKT (in memory only, refreshed with grades).
  List<DktSubjectAverage> get dktAverages => _dktAvg;

  /// Monthly running class/year averages from DKT (in memory only).
  List<DktMonthlyAverage> get dktMonthly => _dktMonthly;

  GradeProvider({
    List<Grade> initialGrades = const [],
    required SettingsProvider settings,
    required UserProvider user,
    required DatabaseProvider database,
    required KretaClient kreta,
  }) {
    _settings = settings;
    _user = user;
    _database = database;
    _kreta = kreta;

    _grades = List.castFrom(initialGrades);
    _lastSeen = DateTime.now();

    if (_grades.isEmpty) restore();
  }

  /// Marks grades as opened. [until]: the arrival time of the last grade the
  /// user actually opened, so one that came in meanwhile stays a surprise.
  /// [notify]: false when called during a build (filter list).
  Future<void> seenAll({DateTime? until, bool notify = true}) async {
    String? userId = _user.id;
    if (userId != null) {
      final seen = until ?? DateTime.now();
      if (!seen.isAfter(_lastSeen) && until != null) return;
      _lastSeen = seen;
      await _database.userStore.storeLastSeen(seen,
          userId: userId, category: LastSeenCategory.surprisegrade);
      if (notify) notifyListeners();
    }
  }

  Future<void> unseenAll() async {
    String? userId = _user.id;
    if (userId != null) {
      final userStore = _database.userStore;
      await userStore.storeLastSeen(DateTime(1969),
          userId: userId, category: LastSeenCategory.surprisegrade);
      _lastSeen = DateTime(1969);
    }
  }

  Future<void> restore() async {
    String? userId = _user.id;

    // Other account's DKT averages must not show until the next fetch.
    _dktAvg = [];
    _dktMonthly = [];

    // Load grades from the database
    if (userId != null) {
      final userQuery = _database.userQuery;

      _grades = await userQuery.getGrades(userId: userId);
      _gradesVersion++;
      await convertBySettings();
      await getGradeStreak();
      final restored = await Future.wait([
        userQuery.getGroupAverages(userId: userId),
        userQuery.getSubjectAverages(userId: userId),
      ]);
      _groupAvg = restored[0] as List<GroupAverage>;
      _subjectAvg = restored[1] as List<SubjectAverage>;
      notifyListeners();
      DateTime lastSeenDB = await userQuery.lastSeen(
          userId: userId, category: LastSeenCategory.surprisegrade);
      if (lastSeenDB.millisecondsSinceEpoch == 0 ||
          lastSeenDB.year == 0 ||
          !_settings.gradeOpeningFun) {
        _lastSeen = DateTime.now();
        await seenAll();
      } else {
        _lastSeen = lastSeenDB;
      }
      notifyListeners();
    }
  }

  // good student mode, renamed subjects
  Future<void> convertBySettings() async {
    Map<String, String> renamedSubjects = _settings.renamedSubjectsEnabled
        ? await _database.userQuery.renamedSubjects(userId: _user.user!.id)
        : {};
    Map<String, String> renamedTeachers = _settings.renamedTeachersEnabled
        ? await _database.userQuery.renamedTeachers(userId: _user.user!.id)
        : {};

    // tantárgyankénti kerekítés; ami nincs benne, a globálisat követi
    Map<String, double> customRoundings =
        await _database.userQuery.getRoundings(userId: _user.user!.id);
    _customRoundings = customRoundings;

    final extras =
        await _database.userQuery.subjectExtras(userId: _user.user!.id);
    for (Grade grade in _grades) {
      extras.applyToSubject(grade.subject);
      grade.subject.renamedTo =
          renamedSubjects.isNotEmpty ? renamedSubjects[grade.subject.id] : null;
      grade.teacher.renamedTo =
          renamedTeachers.isNotEmpty ? renamedTeachers[grade.teacher.id] : null;

      grade.value.value = _settings.goodStudent
          ? (grade.value.percentage ? 100 : 5)
          : grade.json!["SzamErtek"] ?? 0;
      grade.value.valueName = _settings.goodStudent
          ? "Jeles".i18n
          : (grade.value.percentage
              ? '${grade.json!["SzovegesErtek"]}'
              : '${grade.json!["SzovegesErtek"]}'
                  .replaceAll(RegExp(r'[(]+[12345]?[)]'), '')
                  .i18n);
      grade.value.shortName = _settings.goodStudent
          ? "Jeles".i18n
          : '${grade.json!["SzovegesErtekelesRovidNev"]}' != "null" &&
                  '${grade.json!["SzovegesErtekelesRovidNev"]}' != "-" &&
                  '${grade.json!["SzovegesErtekelesRovidNev"]}'
                          .replaceAll(RegExp(r'[0123456789]+[%]?'), '') !=
                      ""
              ? '${grade.json!["SzovegesErtekelesRovidNev"]}'.i18n
              : grade.value.valueName;

      grade.subject.customRounding = customRoundings[grade.subject.id];
    }

    _gradesVersion++;
    notifyListeners();
  }

  /// Egy tárgy saját kerekítése ([rounding] tizedekben, 5.1 = 0,51), vagy
  /// null: vissza a globális beállításra. Azonnal érvényes a jegyeken.
  Future<void> setCustomRounding(String subjectId, double? rounding) async {
    final userId = _user.user?.id;
    if (userId == null) throw "Cannot set rounding for User null";

    final roundings = await _database.userQuery.getRoundings(userId: userId);
    final valid = AverageHelper.parseCustomRounding(rounding);
    if (valid == null) {
      roundings.remove(subjectId);
    } else {
      roundings[subjectId] = valid;
    }
    await _database.userStore.storeRoundings(roundings, userId: userId);
    await convertBySettings();
  }

  // get current grade streak and set it to the user
  Future<void> getGradeStreak() async {
    User? user = _user.user;
    if (user == null) throw "Cannot get Grade Streak for User null";

    // a lista legújabb jeggyel elöl marad, ahogy eddig
    _grades.sort((a, b) => -a.writeDate.compareTo(b.writeDate));
    _gradesVersion++;
    _streak = GradeStreak.of(_grades);

    user.gradeStreak = _streak.fives;
    notifyListeners();
  }

  // Fetches Grades from the Kreta API then stores them in the database
  Future<void> fetch() async {
    User? user = _user.user;
    if (user == null) throw "Cannot fetch Grades for User null";

    if (DemoData.isDemo(user.id)) {
      await store(DemoData.grades);
      await storeGroupAvg(DemoData.groupAverages);
      _dktAvg = DemoData.dktAverages;
      _dktMonthly = DemoData.dktMonthly;
      notifyListeners();
      return;
    }

    String iss = user.instituteCode;

    // Fetch grades and groups in parallel — they are independent endpoints.
    final fetched = await Future.wait([
      _kreta.getAPI(KretaAPI.grades(iss)),
      _kreta.getAPI(KretaAPI.groups(iss)),
    ]);
    List? gradesJson = fetched[0];
    List? groupsJson = fetched[1];

    if (gradesJson == null) throw "Cannot fetch Grades for User ${user.id}";
    List<Grade> grades = parseEach(gradesJson, Grade.fromJson, what: "grade");
    markFirstSeen(grades, _grades, _lastSeen, DateTime.now());

    if (grades.isNotEmpty || _grades.isNotEmpty) await store(grades);

    if (groupsJson == null || groupsJson.isEmpty) {
      throw "Cannot fetch Groups for User ${user.id}";
    }
    _groups = (groupsJson[0]["OktatasNevelesiFeladat"] ?? {})["Uid"] ?? "";

    // Fetch class averages and personal subject averages in parallel.
    final avgFetched = await Future.wait([
      _kreta.getAPI(KretaAPI.groupAverages(iss, _groups)),
      _kreta.getAPI(KretaAPI.averages(iss, _groups)),
    ]);
    // Optional, never fails the grade refresh (parents / no DKT: no data).
    _fetchDktAverages(iss);

    final List? groupAvgJson = avgFetched[0];
    if (groupAvgJson == null) {
      throw "Cannot fetch Class Averages for User ${user.id}";
    }
    final groupAvgs =
        parseEach(groupAvgJson, GroupAverage.fromJson, what: "group average");
    await storeGroupAvg(groupAvgs);

    final List? subjectAvgJson = avgFetched[1];
    if (subjectAvgJson != null) {
      final subjectAvgs = parseEach(subjectAvgJson, SubjectAverage.fromJson,
          what: "subject average");
      await storeSubjectAvg(subjectAvgs);
    }
  }

  Future<void> _fetchDktAverages(String iss) async {
    try {
      final results = await Future.wait([
        _kreta.getAPI(KretaAPI.dktSubjectAverages(iss),
            headers: {"X-version": "2"}, optional: true),
        _kreta.getAPI(KretaAPI.dktMonthlyAverages(iss),
            headers: {"X-version": "2"}, optional: true),
      ]);
      final list = DktSubjectAverage.listFromResponse(results[0]);
      final monthly = DktMonthlyAverage.listFromResponse(results[1]);
      if (list.isEmpty &&
          _dktAvg.isEmpty &&
          monthly.isEmpty &&
          _dktMonthly.isEmpty) {
        return;
      }
      _dktAvg = list;
      _dktMonthly = monthly;
      notifyListeners();
    } catch (e) {
      print("DKT averages: ${e.runtimeType}");
    }
  }

  // Stores Grades in the database
  /// A grade can show up in KRÉTA later than its entry time (RogzitesDatuma),
  /// e.g. a teacher enters it during the lesson and it becomes visible in the
  /// evening. If the user opened grades in between, it would look already
  /// seen and the surprise was skipped. Such a grade gets [Grade.firstSeen]
  /// = [now]; one seen before keeps its mark. Nothing is marked when [old]
  /// is empty (first login: every grade is old news).
  static void markFirstSeen(
      List<Grade> fresh, List<Grade> old, DateTime lastSeen, DateTime now) {
    if (old.isEmpty) return;
    final known = {for (final g in old) g.id: g};
    for (final g in fresh) {
      final before = known[g.id];
      if (before != null) {
        if (before.firstSeen != null) g.firstSeen = before.firstSeen;
      } else if (!g.arrived.isAfter(lastSeen)) {
        g.firstSeen = now;
      }
    }
  }

  Future<void> store(List<Grade> grades) async {
    User? user = _user.user;
    if (user == null) throw "Cannot store Grades for User null";
    String userId = user.id;

    await _database.userStore.storeGrades(grades, userId: userId);
    _grades = grades;
    _gradesVersion++;
    await convertBySettings();
    await getGradeStreak();
  }

  Future<void> storeGroupAvg(List<GroupAverage> groupAvgs) async {
    _groupAvg = groupAvgs;

    User? user = _user.user;
    if (user == null) throw "Cannot store Grades for User null";
    String userId = user.id;
    await _database.userStore.storeGroupAverages(groupAvgs, userId: userId);
    notifyListeners();
  }

  Future<void> storeSubjectAvg(List<SubjectAverage> subjectAvgs) async {
    _subjectAvg = subjectAvgs;

    User? user = _user.user;
    if (user == null) throw "Cannot store Subject Averages for User null";
    String userId = user.id;
    await _database.userStore.storeSubjectAverages(subjectAvgs, userId: userId);
    notifyListeners();
  }
}
