import 'dart:async';
import 'dart:convert';

// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/status_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
import 'package:folio/database/store.dart';
import 'package:folio/database/token_vault.dart';
import 'package:folio/models/settings.dart';
import 'package:folio/models/user.dart';
import 'package:folio_kreta_api/client/client.dart';
import 'package:folio_kreta_api/models/school.dart';
import 'package:folio_kreta_api/models/student.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _MemoryStore implements SecretStore {
  final data = <String, String>{};
  @override
  Future<void> write(String key, String value) async => data[key] = value;
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> delete(String key) async => data.remove(key);
}

/// Remembers which refresh token was stored last.
class _Store implements DatabaseStore {
  final saved = <String>[];
  @override
  Future<void> storeUser(User user) async => saved.add(user.refreshToken);
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Database implements DatabaseProvider {
  @override
  final _Store store = _Store();
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

User _user(String id) => User(
      id: id,
      name: "Teszt Elek",
      username: "a",
      password: "",
      instituteCode: "kamu",
      student: Student(
        id: "s",
        name: "Teszt Elek",
        school: School(instituteCode: "kamu", name: "", city: ""),
        birth: DateTime(2010),
        yearId: "1",
        parents: [],
        gradeDelay: 0,
      ),
      role: Role.student,
      accessToken: "access-old",
      accessTokenExpire: DateTime(2000),
      refreshToken: "old",
    );

http.Response _ok(String token) => http.Response(
    jsonEncode({
      "access_token": "access-$token",
      "refresh_token": token,
      "expires_in": 1800,
    }),
    200);

final _rejected = http.Response('{"error":"invalid_grant"}', 400);

/// KRÉTA replaces the refresh token as soon as it gets the request. If the
/// answer comes after our time limit, it still holds the only valid token.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  var count = 0;
  late List<Completer<http.Response>> answers;
  late List<http.Request> requests;
  late _Database database;
  late StatusProvider status;
  late UserProvider users;
  late User user;
  late KretaClient kreta;

  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/connectivity'),
            (_) async => ['none']);
    answers = [];
    requests = [];
    final settings = SettingsProvider.defaultSettings();
    // The client tracks refreshes per account for the whole process.
    user = _user("a${++count}");
    TokenVault.store = _MemoryStore();
    users = UserProvider(settings: settings)
      ..addUser(user)
      ..selectQuietly(user.id);
    database = _Database();
    status = StatusProvider();
    kreta = KretaClient(
        settings: settings, user: users, database: database, status: status)
      ..client = MockClient((r) {
        requests.add(r);
        final answer = Completer<http.Response>();
        answers.add(answer);
        return answer.future;
      });
  });

  /// Starts a refresh and lets it run into the time limit.
  void timeOut(FakeAsync time) {
    String? result = "pending";
    kreta.refreshLogin().then((r) => result = r);
    time.elapse(KretaClient.requestTimeout + const Duration(seconds: 1));
    expect(result, isNull);
  }

  test('an answer after the time limit is saved', () {
    fakeAsync((time) {
      timeOut(time);
      answers.single.complete(_ok("new"));
      time.flushMicrotasks();
      expect(user.refreshToken, "new");
      expect(kreta.accessToken, "access-new");
      expect(database.store.saved, ["new"]);
    });
  });

  test('the next refresh waits a little for the late answer', () {
    fakeAsync((time) {
      timeOut(time);
      String? result;
      kreta.refreshLogin().then((r) => result = r);
      time.elapse(const Duration(seconds: 1));
      expect(requests, hasLength(1));
      answers.single.complete(_ok("new"));
      time.flushMicrotasks();
      expect(result, "success");
      expect(requests, hasLength(1));
    });
  });

  test('a lost answer does not block later refreshes', () {
    fakeAsync((time) {
      timeOut(time);
      String? result;
      kreta.refreshLogin().then((r) => result = r);
      time.elapse(const Duration(seconds: 10));
      expect(requests, hasLength(2));
      answers.last.complete(_ok("second"));
      time.flushMicrotasks();
      expect(result, "success");
      // The first answer is out of date by now.
      answers.first.complete(_ok("first"));
      time.flushMicrotasks();
      expect(user.refreshToken, "second");
      expect(database.store.saved, ["second"]);
    });
  });

  test('the late answer takes back "log in again"', () {
    fakeAsync((time) {
      timeOut(time);
      kreta.refreshLogin();
      time.elapse(const Duration(seconds: 10));
      answers.last.complete(_rejected);
      time.flushMicrotasks();
      expect(status.expiredUserId, user.id);
      answers.first.complete(_ok("new"));
      time.flushMicrotasks();
      expect(status.expiredUserId, isNull);
      expect(database.store.saved, ["new"]);
    });
  });

  test('signed out in the meantime: revoked, not saved', () {
    fakeAsync((time) {
      timeOut(time);
      users.removeUser(user.id);
      answers.single.complete(_ok("new"));
      time.flushMicrotasks();
      expect(database.store.saved, isEmpty);
      expect(requests.last.url.path, "/connect/revocation");
      expect(requests.last.bodyFields["token"], "new");
    });
  });

  test('a late error changes nothing', () {
    fakeAsync((time) {
      timeOut(time);
      answers.single.completeError(http.ClientException("closed"));
      time.flushMicrotasks();
      expect(user.refreshToken, "old");
      expect(database.store.saved, isEmpty);
    });
  });
}
