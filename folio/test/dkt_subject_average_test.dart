import 'package:flutter_test/flutter_test.dart';
import 'package:folio_kreta_api/models/dkt_subject_average.dart';

void main() {
  // Shape of DKT riport/001 (values made up).
  final response = {
    "data": [
      {
        "oktatasiAzonosito": "70000000000",
        "anyjaNeve": "Minta Anna",
        "szuletesiIdo": "2008-01-01T00:00:00",
        "tantargyId": 111,
        "tantargyNev": "Matematika",
        "tanuloTantargyAtlag": 4.0,
        "osztalyTantargyAtlag": 3.09,
        "evfolyamTantargyAtlag": 3.37,
      },
      {
        "tantargyId": 222,
        "tantargyNev": "Osztályfőnöki",
        "osztalyTantargyAtlag": null,
        "evfolyamTantargyAtlag": 0,
      },
      {"tantargyId": 333, "tantargyNev": "Történelem", "osztalyTantargyAtlag": 2.77},
      {"tantargyNev": null, "osztalyTantargyAtlag": 4.0},
      "garbage",
    ]
  };

  test('parses subjects with averages, skips empty rows', () {
    final list = DktSubjectAverage.listFromResponse(response);
    expect(list.map((e) => e.subjectName), ["Matematika", "Történelem"]);
    expect(list[0].classAverage, 3.09);
    expect(list[0].yearAverage, 3.37);
    expect(list[1].yearAverage, isNull);
  });

  test('keeps no personal data', () {
    final a = DktSubjectAverage.listFromResponse(response).first;
    final text = "${a.subjectId}|${a.subjectName}|${a.classAverage}|${a.yearAverage}";
    expect(text.contains("Minta"), isFalse);
    expect(text.contains("70000000000"), isFalse);
  });

  test('bad answers give an empty list', () {
    expect(DktSubjectAverage.listFromResponse(null), isEmpty);
    expect(DktSubjectAverage.listFromResponse("x"), isEmpty);
    expect(DktSubjectAverage.listFromResponse({"error": {}}), isEmpty);
  });

  test('find by id, then by name', () {
    final list = DktSubjectAverage.listFromResponse(response);
    expect(DktSubjectAverage.find(list, "333", "whatever")?.subjectName,
        "Történelem");
    expect(DktSubjectAverage.find(list, "x", " matematika ")?.classAverage,
        3.09);
    expect(DktSubjectAverage.find(list, "x", "Fizika"), isNull);
  });
}
