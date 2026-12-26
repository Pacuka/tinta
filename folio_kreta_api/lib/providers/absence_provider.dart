// ignore_for_file: no_leading_underscores_for_local_identifiers, use_build_context_synchronously

import 'package:folio/helpers/rounding_limits.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/models/user.dart';
import 'package:folio_kreta_api/client/api.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_kreta_api/demo/demo_data.dart';
import 'package:folio_kreta_api/models/absence.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:folio_kreta_api/models/parse_each.dart';

class AbsenceProvider with ChangeNotifier {
  late List<Absence> _absences;
  late BuildContext _context;
  List<Absence> get absences => _absences;

  AbsenceProvider({
    List<Absence> initialAbsences = const [],
    required BuildContext context,
  }) {
    _absences = List.castFrom(initialAbsences);
    _context = context;

    if (_absences.isEmpty) restore();
  }

  Future<void> restore() async {
    String? userId = Provider.of<UserProvider>(_context, listen: false).id;

    // Load absences from the database
    if (userId != null) {
      var dbAbsences =
          await Provider.of<DatabaseProvider>(_context, listen: false)
              .userQuery
              .getAbsences(userId: userId);
      _absences = dbAbsences;
      await convertBySettings();
    }
  }

  // for renamed subjects
  Future<void> convertBySettings() async {
    final _database = Provider.of<DatabaseProvider>(_context, listen: false);
    Map<String, String> renamedSubjects =
        (await _database.query.getSettings(_database)).renamedSubjectsEnabled
            ? await _database.userQuery.renamedSubjects(
                userId:
                    Provider.of<UserProvider>(_context, listen: false).user!.id)
            : {};
    Map<String, String> renamedTeachers =
        (await _database.query.getSettings(_database)).renamedTeachersEnabled
            ? await _database.userQuery.renamedTeachers(
                userId:
                    Provider.of<UserProvider>(_context, listen: false).user!.id)
            : {};

    // tantárgyankénti kerekítés; ami nincs benne, a globálisat követi
    Map<String, RoundingLimits> customRoundings = await _database.userQuery
        .getRoundings(
            userId:
                Provider.of<UserProvider>(_context, listen: false).user!.id);

    final extras = await _database.userQuery.subjectExtras(
        userId: Provider.of<UserProvider>(_context, listen: false).user!.id);
    for (Absence absence in _absences) {
      extras.applyToSubject(absence.subject);
      absence.subject.renamedTo = renamedSubjects.isNotEmpty
          ? renamedSubjects[absence.subject.id]
          : null;
      absence.teacher.renamedTo = renamedTeachers.isNotEmpty
          ? renamedTeachers[absence.teacher.id]
          : null;

      absence.subject.customRounding = customRoundings[absence.subject.id];
    }

    notifyListeners();
  }

  // Fetches Absences from the Kreta API then stores them in the database
  Future<void> fetch() async {
    User? user = Provider.of<UserProvider>(_context, listen: false).user;
    if (user == null) throw "Cannot fetch Absences for User null";

    if (DemoData.isDemo(user.id)) {
      await store(DemoData.absences);
      return;
    }

    String iss = user.instituteCode;

    List? absencesJson = await Provider.of<KretaClient>(_context, listen: false)
        .getAPI(KretaAPI.absences(iss));
    if (absencesJson == null) throw "Cannot fetch Absences for User ${user.id}";
    List<Absence> absences =
        parseEach(absencesJson, Absence.fromJson, what: "absence");

    if (absences.isNotEmpty || _absences.isNotEmpty) await store(absences);
  }

  // Stores Absences in the database
  Future<void> store(List<Absence> absences) async {
    User? user = Provider.of<UserProvider>(_context, listen: false).user;
    if (user == null) throw "Cannot store Absences for User null";
    String userId = user.id;

    await Provider.of<DatabaseProvider>(_context, listen: false)
        .userStore
        .storeAbsences(absences, userId: userId);
    _absences = absences;
    await convertBySettings();
  }
}
