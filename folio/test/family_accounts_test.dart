import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/family_accounts.dart';
import 'package:folio/models/user.dart';
import 'package:folio_kreta_api/models/school.dart';
import 'package:folio_kreta_api/models/student.dart';

User login(String id,
        {String name = 'Kiss Bence',
        String school = 'suli',
        String parent = '',
        Role role = Role.parent}) =>
    User(
      id: id,
      name: name,
      username: id,
      password: '',
      instituteCode: school,
      student: Student(
        id: id,
        name: name,
        school: School(instituteCode: school, name: '$school iskola', city: ''),
        birth: DateTime(2012, 5, 6),
        yearId: '1',
        parents: [],
        gradeDelay: 0,
      ),
      role: role,
      parentFirstName: parent,
      accessToken: '',
      accessTokenExpire: DateTime(2030),
      refreshToken: '',
    );

void main() {
  final eva = login('a', parent: 'Éva');
  final peter = login('b', parent: 'Péter');
  final music = login('c', school: 'zene', parent: 'Éva');
  final sister = login('d', name: 'Kiss Anna', parent: 'Éva');

  test('two parents: the child is listed once, the selected login wins', () {
    expect(onePerChild([eva, peter, sister]).map((u) => u.id), ['a', 'd']);
    expect(onePerChild([eva, peter, sister], selectedId: 'b').map((u) => u.id),
        ['b', 'd']);
  });

  test('one child in two schools stays two entries', () {
    expect(onePerChild([eva, music]), hasLength(2));
  });

  test('two parents: only one login notifies about the child', () {
    final all = [peter, eva, music, sister];
    expect(speaksForChild(eva, all), isTrue);
    expect(speaksForChild(peter, all), isFalse);
    expect(speaksForChild(eva, all, selectedId: 'b'), isFalse);
    expect(speaksForChild(peter, all, selectedId: 'b'), isTrue);
    // the other school and the sister are not affected
    expect(speaksForChild(music, all, selectedId: 'b'), isTrue);
    expect(speaksForChild(sister, all, selectedId: 'b'), isTrue);
  });

  test('the hint appears only where two logins look the same', () {
    expect(accountHint(eva, [eva, sister]), isNull);
    expect(accountHint(eva, [eva, peter]), 'Éva');
    expect(accountHint(eva, [eva, music]), 'suli iskola');
    expect(accountHint(eva, [eva, peter, music]), 'suli iskola, Éva');
    expect(withHint('Bence', peter, [eva, peter]), 'Bence (Péter)');
    // the child's own login next to a parent's
    final own = login('e', role: Role.student);
    expect(accountHint(own, [own, eva]), isNull);
    expect(accountHint(eva, [own, eva]), 'Éva');
  });
}
