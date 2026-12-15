/// Class and year averages of one subject, from the DKT study report
/// (riport/001). KRÉTA can hide class averages in the mobile API while DKT
/// still shows them to the student.
///
/// The report rows also carry personal data (OM id, birth data, mother's
/// name): only the subject and the averages are kept, nothing else.
class DktSubjectAverage {
  final String subjectId;
  final String subjectName;
  final double? classAverage;
  final double? yearAverage;

  const DktSubjectAverage({
    required this.subjectId,
    required this.subjectName,
    this.classAverage,
    this.yearAverage,
  });

  static double? _num(Object? v) {
    if (v is num && v > 0) return v.toDouble();
    return null;
  }

  /// null when the row has no subject or no usable average.
  static DktSubjectAverage? fromJson(Map json) {
    final name = json["tantargyNev"];
    if (name is! String || name.isEmpty) return null;
    final classAvg = _num(json["osztalyTantargyAtlag"]);
    final yearAvg = _num(json["evfolyamTantargyAtlag"]);
    if (classAvg == null && yearAvg == null) return null;
    return DktSubjectAverage(
      subjectId: "${json["tantargyId"] ?? ""}",
      subjectName: name,
      classAverage: classAvg,
      yearAverage: yearAvg,
    );
  }

  /// Parses the `{data: [...]}` answer of riport/001.
  static List<DktSubjectAverage> listFromResponse(Object? res) {
    final data = res is Map ? res["data"] : null;
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map(DktSubjectAverage.fromJson)
        .whereType<DktSubjectAverage>()
        .toList();
  }

  /// The row for a subject: by KRÉTA id first, then by original name.
  static DktSubjectAverage? find(
      List<DktSubjectAverage> list, String id, String name) {
    for (final a in list) {
      if (a.subjectId.isNotEmpty && a.subjectId == id) return a;
    }
    final n = name.trim().toLowerCase();
    for (final a in list) {
      if (a.subjectName.trim().toLowerCase() == n) return a;
    }
    return null;
  }
}
