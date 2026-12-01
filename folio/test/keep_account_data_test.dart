import 'package:flutter_test/flutter_test.dart';
import 'package:folio/models/user.dart';
import 'package:folio_kreta_api/models/school.dart';
import 'package:folio_kreta_api/models/student.dart';

User _user({
  String username = "72512345678",
  String institute = "iskola-1",
  Role role = Role.student,
  String? id,
  String nickname = "",
  String picture = "",
  int streak = 0,
  String refresh = "r",
}) =>
    User(
      id: id,
      name: "Teszt Elek",
      username: username,
      password: "",
      instituteCode: institute,
      student: Student(
        id: "s",
        name: "Teszt Elek",
        school: School(instituteCode: institute, name: "", city: ""),
        birth: DateTime(2010),
        yearId: "1",
        parents: [],
        gradeDelay: 0,
      ),
      role: role,
      nickname: nickname,
      picture: picture,
      gradeStreak: streak,
      accessToken: "a",
      accessTokenExpire: DateTime(2026),
      refreshToken: refresh,
    );

void main() {
  test('same student, same school, same role: same account', () {
    expect(isSameAccount(_user(), _user()), isTrue);
  });

  test('other student, school or role: different account', () {
    expect(isSameAccount(_user(), _user(username: "other")), isFalse);
    expect(isSameAccount(_user(), _user(institute: "iskola-2")), isFalse);
    expect(isSameAccount(_user(), _user(role: Role.parent)), isFalse);
  });

  test('re-login keeps the old id and profile, takes the new tokens', () {
    final old = _user(
        id: "old-id", nickname: "Pacuka", picture: "pic", streak: 4,
        refresh: "dead");
    final fresh = _user(refresh: "new");
    keepAccountData(fresh, old);
    expect(fresh.id, "old-id");
    expect(fresh.nickname, "Pacuka");
    expect(fresh.picture, "pic");
    expect(fresh.gradeStreak, 4);
    expect(fresh.refreshToken, "new");
  });
}
