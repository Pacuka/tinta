import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/contact_form.dart';

void main() {
  test('email check', () {
    expect(contactEmailProblem(''), isNull);
    expect(contactEmailProblem(' kovacs.anna@gmail.com '), isNull);
    expect(contactEmailProblem('kovacs.anna@gmail'), 'contact_bad_email');
    expect(contactEmailProblem('kovacs anna@gmail.com'), 'contact_bad_email');
    expect(contactEmailProblem('@gmail.com'), 'contact_bad_email');
  });

  test('phone check', () {
    expect(contactPhoneProblem(''), isNull);
    expect(contactPhoneProblem('+36 30 123 4567'), isNull);
    expect(contactPhoneProblem('06-30/123-4567'), isNull);
    expect(contactPhoneProblem('(1) 999 1700'), isNull);
    expect(contactPhoneProblem('12345'), 'contact_bad_phone');
    expect(contactPhoneProblem('+36 30 abc'), 'contact_bad_phone');
    expect(contactPhoneProblem('1234567890123456'), 'contact_bad_phone');
  });

  test('save result', () {
    expect(contactSaveProblem(200, ''), isNull);
    expect(contactSaveProblem(204, null), isNull);
    expect(contactSaveProblem(null, null), 'contact_save_network');
    expect(
        contactSaveProblem(400,
            '{"ExceptionId":"1","ExceptionType":"FunkcioKikapcsolva","Message":"A funkció ki van kapcsolva!","ErrorList":null}'),
        'contact_save_disabled');
    expect(contactSaveProblem(403, 'permission_denied'), 'contact_save_disabled');
    expect(contactSaveProblem(500, '{"ExceptionType":"None"}'),
        'contact_save_failed');
  });
}
