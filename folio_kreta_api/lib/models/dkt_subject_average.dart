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

/// Class and year averages of one subject up to a month, from the DKT
/// report riport/002. The values are running averages (everything up to
/// that month); months still ahead repeat the last value.
///
/// Like riport/001, the rows carry personal data: only subject, month and
/// averages are kept.
class DktMonthlyAverage {
  final String subjectId;
  final String subjectName;
  final int month; // 1..12
  final double? classAverage;
  final double? yearAverage;

  const DktMonthlyAverage({
    required this.subjectId,
    required this.subjectName,
    required this.month,
    this.classAverage,
    this.yearAverage,
  });

  static DktMonthlyAverage? fromJson(Map json) {
    final name = json["tantargyNev"];
    final month = json["honap"];
    if (name is! String || name.isEmpty) return null;
    if (month is! int || month < 1 || month > 12) return null;
    final classAvg = DktSubjectAverage._num(json["osztalyTantargyAtlag"]);
    final yearAvg = DktSubjectAverage._num(json["evfolyamTantargyAtlag"]);
    if (classAvg == null && yearAvg == null) return null;
    return DktMonthlyAverage(
      subjectId: "${json["tantargyId"] ?? ""}",
      subjectName: name,
      month: month,
      classAverage: classAvg,
      yearAverage: yearAvg,
    );
  }

  /// Parses the `{data: [...]}` answer of riport/002.
  static List<DktMonthlyAverage> listFromResponse(Object? res) {
    final data = res is Map ? res["data"] : null;
    if (data is! List) return const [];
    return data
        .whereType<Map>()
        .map(DktMonthlyAverage.fromJson)
        .whereType<DktMonthlyAverage>()
        .toList();
  }

  /// Month → class average of one subject (by KRÉTA id first, then by
  /// original name). Empty when DKT has nothing for it.
  static Map<int, double> classByMonth(
      List<DktMonthlyAverage> list, String id, String name) {
    var rows = list.where((a) => a.subjectId.isNotEmpty && a.subjectId == id);
    if (rows.isEmpty) {
      final n = name.trim().toLowerCase();
      rows = list.where((a) => a.subjectName.trim().toLowerCase() == n);
    }
    return {
      for (final a in rows)
        if (a.classAverage != null) a.month: a.classAverage!,
    };
  }
}
