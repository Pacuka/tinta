import 'package:flutter_test/flutter_test.dart';
import 'package:folio_kreta_api/models/student.dart';

/// The server may answer the profile request with an error in JSON. That must
/// not become a student with an empty name, saved over the real one.
void main() {
  test('an error answer is not a student', () {
    expect(Student.tryParse({'error': 'unauthorized'}), isNull);
    expect(Student.tryParse({'Message': 'Szerver hiba'}), isNull);
    expect(Student.tryParse({'Uid': '1', 'Nev': ' '}), isNull);
    expect(Student.tryParse([]), isNull);
    expect(Student.tryParse(null), isNull);
  });

  test('a real answer is parsed', () {
    final student = Student.tryParse({'Uid': '1', 'Nev': 'Kiss Bence'});
    expect(student?.name, 'Kiss Bence');
  });

  test('the birth name is enough', () {
    expect(Student.tryParse({'SzuletesiNev': 'Kiss Bence'})?.name, 'Kiss Bence');
  });
}
