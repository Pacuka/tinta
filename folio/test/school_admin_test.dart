import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/school_admin.dart';

void main() {
  test('study kit', () {
    final k = StudyKit.fromJson({
      "IsIgenyelt": true,
      "OsztasKezdete": "2026-08-25T00:00:00Z",
      "OsztasVege": "2026-09-05T00:00:00Z",
      "Atvetel": null,
      "RgykList": [],
    })!;
    expect(k.requested, isTrue);
    expect(k.handOutFrom!.year, 2026);
    expect(k.pickedUp, isNull);
    expect(StudyKit.fromJson(null), isNull);
    expect(StudyKit.fromJson({"x": 1}), isNull);
    expect(StudyKit.fromJson("permission_denied"), isNull);
  });

  test('licence application keeps only name and approval', () {
    final a = LicenseApplication.fromJson({
      "id": 5,
      "vezetekNev": "Kamu",
      "utoNev": "Diák",
      "nevElotag": null,
      "szuletesiDatum": "2008-03-14",
      "gondviseloJovahagyta": false,
    })!;
    expect(a.studentName, "Kamu Diák");
    expect(a.approved, isFalse);
    expect(LicenseApplication.fromJson({"id": null}), isNull);
    expect(LicenseApplication.fromJson([]), isNull);
  });

  test('device registration', () {
    expect(deviceRegisteredAt(null), isNull);
    expect(deviceRegisteredAt({"Id": null}), isNull);
    expect(deviceRegisteredAt({"Id": "x", "RegisztracioIdopontja": "2026-09-01T10:00:00Z"})!.year, 2026);
  });
}
