import 'package:folio/helpers/average_helper.dart';
import 'package:folio/helpers/token_log.dart';
import 'package:folio/database/token_vault.dart';
import 'dart:convert';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/models/linked_account.dart';
import 'package:folio/helpers/notification_helper.dart';
import 'package:folio/models/self_note.dart';
import 'package:folio/models/subject_lesson_count.dart';
import 'package:folio/models/user.dart';
import 'package:folio/models/subject_extras.dart';
import 'package:folio_kreta_api/models/week.dart';
// ignore: depend_on_referenced_packages
import 'package:sqflite_common/sqlite_api.dart';

// Models
import 'package:folio/models/settings.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio_kreta_api/models/grade.dart';
import 'package:folio_kreta_api/models/lesson.dart';
import 'package:folio_kreta_api/models/exam.dart';
import 'package:folio_kreta_api/models/homework.dart';
import 'package:folio_kreta_api/models/message.dart';
import 'package:folio_kreta_api/models/note.dart';
import 'package:folio_kreta_api/models/event.dart';
import 'package:folio_kreta_api/models/absence.dart';
import 'package:folio_kreta_api/models/group_average.dart';
import 'package:folio_kreta_api/models/subject_average.dart';

/// Subject/teacher renames (id -> new name). An empty name means "not
/// renamed": older versions saved "" for the field left blank, which showed
/// up as an empty teacher name.
Map<String, String> decodeRenames(String? json) {
  if (json == null) return {};
  return {
    for (final e in (jsonDecode(json) as Map).entries)
      if (e.value != null && e.value.toString().trim().isNotEmpty)
        e.key.toString(): e.value.toString().trim(),
  };
}

class DatabaseQuery {
  DatabaseQuery({required this.db});

  final Database db;

  Future<SettingsProvider> getSettings(DatabaseProvider database) async {
    Map settingsMap = (await db.query("settings")).elementAt(0);
    SettingsProvider settings =
        SettingsProvider.fromMap(settingsMap, database: database);
    return settings;
  }

  Future<UserProvider> getUsers(SettingsProvider settings) async {
    var userProvider = UserProvider(settings: settings);
    List<Map> usersMap = await db.query("users");
    if (usersMap.isEmpty) {
      // Fresh install: bring back the accounts kept in the Keychain (iOS).
      final recovered = await TokenVault.recoverAccounts();
      for (final row in recovered) {
        await db.insert(
            "users", {...row, for (final c in TokenVault.secretColumns) c: ""},
            conflictAlgorithm: ConflictAlgorithm.ignore);
        await db.insert("user_data", {"id": row["id"]},
            conflictAlgorithm: ConflictAlgorithm.ignore);
      }
      if (recovered.isNotEmpty) {
        TokenLog.add("fiok-visszaallitas", {"db": recovered.length});
        usersMap = await db.query("users");
      }
    }
    // Secure storage reads one by one cost ~40 ms per account at startup;
    // they don't depend on each other, so they run together.
    final allRestored = await Future.wait([
      for (final user in usersMap)
        TokenVault.restore(
            user["id"].toString(), Map<String, dynamic>.from(user)),
    ]);
    for (var i = 0; i < usersMap.length; i++) {
      final id = usersMap[i]["id"].toString();
      final restored = allRestored[i];
      if (restored.needsMigration) {
        // Older version: move the inline tokens to secure storage now.
        final row = await TokenVault.stash(id, restored.row);
        await db.update("users", row, where: "id = ?", whereArgs: [id]);
      }
      final loaded = User.fromMap(restored.row);
      TokenLog.add("betoltes", {
        "rt": TokenLog.fingerprint(loaded.refreshToken),
        "honnan": restored.needsMigration ? "adatbazis" : "tarolo",
      });
      userProvider.addUser(loaded);
    }
    if (userProvider
        .getUsers()
        .map((e) => e.id)
        .contains(settings.lastAccountId)) {
      userProvider.setUser(settings.lastAccountId);
    } else {
      if (usersMap.isNotEmpty) {
        userProvider.setUser(userProvider.getUsers().first.id);
        settings.update(lastAccountId: userProvider.id);
      }
    }
    return userProvider;
  }
}

class UserDatabaseQuery {
  UserDatabaseQuery({required this.db});

  final Database db;

  Future<List<Grade>> getGrades({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? gradesJson = userData.elementAt(0)["grades"] as String?;
    if (gradesJson == null) return [];
    List<Grade> grades =
        (jsonDecode(gradesJson) as List).map((e) => Grade.fromJson(e)).toList();
    return grades;
  }

  Future<Map<Week, List<Lesson>>> getLessons({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return {};
    String? lessonsJson = userData.elementAt(0)["timetable"] as String?;
    if (lessonsJson == null) return {};
    if (jsonDecode(lessonsJson) is List) return {};
    Map<Week, List<Lesson>> lessons =
        (jsonDecode(lessonsJson) as Map).cast<String, List>().map((key, value) {
      return MapEntry(
          Week.fromId(int.parse(key)),
          value
              .cast<Map<String, Object?>>()
              .map((e) => Lesson.fromJson(e))
              .toList());
    }).cast();
    return lessons;
  }

  Future<List<Exam>> getExams({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? examsJson = userData.elementAt(0)["exams"] as String?;
    if (examsJson == null) return [];
    List<Exam> exams =
        (jsonDecode(examsJson) as List).map((e) => Exam.fromJson(e)).toList();
    return exams;
  }

  Future<List<Homework>> getHomework({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? homeworkJson = userData.elementAt(0)["homework"] as String?;
    if (homeworkJson == null) return [];
    List<Homework> homework = (jsonDecode(homeworkJson) as List)
        .map((e) => Homework.fromJson(e))
        .toList();
    return homework;
  }

  Future<List<Message>> getMessages({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? messagesJson = userData.elementAt(0)["messages"] as String?;
    if (messagesJson == null) return [];
    List<Message> messages = (jsonDecode(messagesJson) as List)
        .map((e) => Message.fromJson(e))
        .toList();
    return messages;
  }

  Future<List<SendRecipient>> getRecipients({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? recipientsJson = userData.elementAt(0)["recipients"] as String?;
    if (recipientsJson == null) return [];
    List<SendRecipient> recipients = (jsonDecode(recipientsJson) as List)
        .map((e) => SendRecipient.fromJson(
            e,
            SendRecipientType.fromJson(e != null
                ? (e['tipus'] ??
                    {
                      'azonosito': '',
                      'kod': '',
                      'leiras': '',
                      'nev': '',
                      'rovidNev': ''
                    })
                : {
                    'azonosito': '',
                    'kod': '',
                    'leiras': '',
                    'nev': '',
                    'rovidNev': ''
                  })))
        .toList();
    return recipients;
  }

  Future<List<Note>> getNotes({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? notesJson = userData.elementAt(0)["notes"] as String?;
    if (notesJson == null) return [];
    List<Note> notes =
        (jsonDecode(notesJson) as List).map((e) => Note.fromJson(e)).toList();
    return notes;
  }

  Future<List<Event>> getEvents({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? eventsJson = userData.elementAt(0)["events"] as String?;
    if (eventsJson == null) return [];
    List<Event> events =
        (jsonDecode(eventsJson) as List).map((e) => Event.fromJson(e)).toList();
    return events;
  }

  Future<List<Absence>> getAbsences({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? absencesJson = userData.elementAt(0)["absences"] as String?;
    if (absencesJson == null) return [];
    List<Absence> absences = (jsonDecode(absencesJson) as List)
        .map((e) => Absence.fromJson(e))
        .toList();
    return absences;
  }

  Future<List<GroupAverage>> getGroupAverages({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? groupAveragesJson =
        userData.elementAt(0)["group_averages"] as String?;
    if (groupAveragesJson == null) return [];
    List<GroupAverage> groupAverages = (jsonDecode(groupAveragesJson) as List)
        .map((e) => GroupAverage.fromJson(e))
        .toList();
    return groupAverages;
  }

  Future<List<SubjectAverage>> getSubjectAverages(
      {required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? subjectAveragesJson =
        userData.elementAt(0)["subject_averages"] as String?;
    if (subjectAveragesJson == null) return [];
    List<SubjectAverage> subjectAverages =
        (jsonDecode(subjectAveragesJson) as List)
            .map((e) => SubjectAverage.fromJson(e))
            .toList();
    return subjectAverages;
  }

  Future<SubjectLessonCount> getSubjectLessonCount(
      {required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return SubjectLessonCount.fromMap({});
    String? lessonCountJson =
        userData.elementAt(0)["subject_lesson_count"] as String?;
    if (lessonCountJson == null) return SubjectLessonCount.fromMap({});
    SubjectLessonCount lessonCount =
        SubjectLessonCount.fromMap(jsonDecode(lessonCountJson) as Map);
    return lessonCount;
  }

  Future<DateTime> lastSeen(
      {required String userId, required LastSeenCategory category}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return DateTime(0);
    int? lastSeenDate =
        userData.elementAt(0)["last_seen_${category.name}"] as int?;
    if (lastSeenDate == null) return DateTime(0);
    DateTime lastSeen = DateTime.fromMillisecondsSinceEpoch(lastSeenDate);
    return lastSeen;
  }

  // renamed things
  Future<Map<String, String>> renamedSubjects({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return {};
    String? renamedSubjectsJson =
        userData.elementAt(0)["renamed_subjects"] as String?;
    return decodeRenames(renamedSubjectsJson);
  }

  Future<Map<String, String>> renamedTeachers({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return {};
    String? renamedTeachersJson =
        userData.elementAt(0)["renamed_teachers"] as String?;
    return decodeRenames(renamedTeachersJson);
  }

  /// Own subject icons / subject colours / room names, see [SubjectExtras].
  Future<SubjectExtras> subjectExtras({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return SubjectExtras.empty;
    final row = userData.elementAt(0);
    return SubjectExtras(
      icons: decodeRenames(row["subject_icons"] as String?),
      colors: decodeRenames(row["subject_colors"] as String?),
      rooms: decodeRenames(row["renamed_rooms"] as String?),
      hiddenLessons: decodeRenames(row["hidden_lessons"] as String?),
    );
  }

  // goal planner
  Future<Map<String, String>> subjectGoalPlans({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return {};
    String? goalPlansJson = userData.elementAt(0)["goal_plans"] as String?;
    if (goalPlansJson == null) return {};
    return (jsonDecode(goalPlansJson) as Map)
        .map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  Future<Map<String, String>> subjectGoalAverages(
      {required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return {};
    String? goalAvgsJson = userData.elementAt(0)["goal_averages"] as String?;
    if (goalAvgsJson == null) return {};
    return (jsonDecode(goalAvgsJson) as Map)
        .map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  Future<Map<String, String>> subjectGoalBefores(
      {required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return {};
    String? goalBeforesJson = userData.elementAt(0)["goal_befores"] as String?;
    if (goalBeforesJson == null) return {};
    return (jsonDecode(goalBeforesJson) as Map)
        .map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  Future<Map<String, String>> subjectGoalPinDates(
      {required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return {};
    String? goalPinDatesJson =
        userData.elementAt(0)["goal_pin_dates"] as String?;
    if (goalPinDatesJson == null) return {};
    return (jsonDecode(goalPinDatesJson) as Map)
        .map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  // get todo items and notes
  Future<Map<String, bool>> toDoItems({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return {};
    String? toDoItemsJson = userData.elementAt(0)["todo_items"] as String?;
    if (toDoItemsJson == null) return {};
    return (jsonDecode(toDoItemsJson) as Map).map((key, value) =>
        MapEntry(key.toString(), value.toString().toLowerCase() == 'true'));
  }

  Future<List<SelfNote>> getSelfNotes({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? selfNotesJson = userData.elementAt(0)["self_notes"] as String?;
    if (selfNotesJson == null) return [];
    List<SelfNote> selfNotes = (jsonDecode(selfNotesJson) as List)
        .map((e) => SelfNote.fromJson(e))
        .toList();
    return selfNotes;
  }

  Future<List<TodoItem>> getTodoItems({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? todoItemsJson = userData.elementAt(0)["self_todo"] as String?;
    if (todoItemsJson == null) return [];
    List<TodoItem> todoItems = (jsonDecode(todoItemsJson) as List)
        .map((e) => TodoItem.fromJson(e))
        .toList();
    return todoItems;
  }

  /// Tantárgyankénti kerekítés (tárgy id → tizedekben, 5.1 = 0,51). Csak az
  /// érvényes bejegyzések: ami hiányzik, az a globális beállítást követi.
  Future<Map<String, double>> getRoundings({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return {};
    String? roundingsJson = userData.elementAt(0)["roundings"] as String?;
    if (roundingsJson == null || roundingsJson.isEmpty) return {};
    final Object? decoded;
    try {
      decoded = jsonDecode(roundingsJson);
    } on FormatException {
      return {};
    }
    if (decoded is! Map) return {};
    return {
      for (final e in decoded.entries)
        if (AverageHelper.parseCustomRounding(e.value) case final v?)
          e.key.toString(): v,
    };
  }

  Future<Map<String, String>> getGradeRarities({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return {};
    String? raritiesJson = userData.elementAt(0)["grade_rarities"] as String?;
    if (raritiesJson == null) return {};
    return (jsonDecode(raritiesJson) as Map)
        .map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  Future<List<LinkedAccount>> getLinkedAccounts(
      {required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return [];
    String? accountsJson = userData.elementAt(0)["linked_accounts"] as String?;
    if (accountsJson == null) return [];
    List<LinkedAccount> accounts = (jsonDecode(accountsJson) as List)
        .map((e) => LinkedAccount.fromJson(e))
        .toList();
    return accounts;
  }

  Future<Map<String, String>> getCustomLessonDescriptions(
      {required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return {};
    String? descJson = userData.elementAt(0)["custom_lesson_desc"] as String?;
    if (descJson == null) return {};
    return (jsonDecode(descJson) as Map)
        .map((key, value) => MapEntry(key.toString(), value.toString()));
  }

  /// Returns (registrationId, fcmToken). Both empty strings if not registered.
  Future<({String registrationId, String fcmToken})>
      getNotificationSubscription({required String userId}) async {
    List<Map> userData =
        await db.query("user_data", where: "id = ?", whereArgs: [userId]);
    if (userData.isEmpty) return (registrationId: '', fcmToken: '');
    return (
      registrationId:
          (userData.first["notification_registration_id"] as String?) ?? '',
      fcmToken: (userData.first["notification_fcm_token"] as String?) ?? '',
    );
  }
}
