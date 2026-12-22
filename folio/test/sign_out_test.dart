import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:folio/api/providers/database_provider.dart';
import 'package:folio/api/providers/status_provider.dart';
import 'package:folio/api/providers/user_provider.dart';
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

User _user(String id) => User(
      id: id,
      name: "Teszt Elek",
      username: id,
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
      accessToken: "access-$id",
      accessTokenExpire: DateTime(2100),
      refreshToken: "refresh-$id",
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<http.Request> requests;

  /// A client whose selected account is [current].
  KretaClient clientFor(User current, {bool offline = false}) {
    final settings = SettingsProvider.defaultSettings();
    final users = UserProvider(settings: settings)
      ..addUser(current)
      ..selectQuietly(current.id);
    return KretaClient(
      settings: settings,
      user: users,
      database: DatabaseProvider(),
      status: StatusProvider(),
    )..client = MockClient((r) async {
        requests.add(r);
        if (offline) throw http.ClientException("offline");
        return http.Response("[]", 200);
      });
  }

  setUp(() {
    requests = [];
    TokenVault.store = _MemoryStore();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('dev.fluttercommunity.plus/connectivity'),
            (_) async => ['none']);
  });

  test('signing out revokes the refresh token at KRÉTA', () async {
    await clientFor(_user("b")).signOut(_user("a"));
    await pumpEventQueue();
    expect(requests.single.url.path, "/connect/revocation");
    expect(requests.single.bodyFields["token"], "refresh-a");
    expect(requests.single.bodyFields["client_id"],
        "kreta-ellenorzo-student-mobile-ios");
  });

  test('a token rotated by a background run is revoked too', () async {
    final a = _user("a");
    await TokenVault.stash("a", {...a.toMap(), "refresh_token": "rotated"});
    await clientFor(_user("b")).signOut(a);
    await pumpEventQueue();
    expect(requests.map((r) => r.bodyFields["token"]),
        unorderedEquals(["refresh-a", "rotated"]));
  });

  test('signing out offline does not fail', () async {
    await clientFor(_user("b"), offline: true).signOut(_user("a"));
    await pumpEventQueue();
    expect(requests, hasLength(1));
  });

  test('the demo account sends nothing', () async {
    await clientFor(_user("b")).signOut(User.demo());
    await pumpEventQueue();
    expect(requests, isEmpty);
  });

  test('the next account does not use the signed out one\'s token', () async {
    final a = _user("a");
    final kreta = clientFor(_user("b"))
      ..accessToken = a.accessToken
      ..refreshToken = a.refreshToken;
    await kreta.signOut(a);
    await pumpEventQueue();
    requests.clear();
    await kreta.getAPI("https://kamu.e-kreta.hu/x");
    expect(requests.single.headers["authorization"], "Bearer access-b");
  });
}
