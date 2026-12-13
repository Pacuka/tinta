import 'package:folio_kreta_api/models/grade.dart';

/// All grades as a CSV that Excel / Google Sheets open with Hungarian
/// settings: ';' separator, UTF-8 BOM, decimal comma not needed (integers).
/// Keeps the grades after the school year ends, when KRÉTA stops serving them.
String gradesCsv(List<Grade> grades, {Map<String, String>? header}) {
  final h = header ??
      const {
        "date": "Dátum",
        "subject": "Tantárgy",
        "grade": "Jegy",
        "weight": "Súly (%)",
        "type": "Típus",
        "topic": "Téma",
        "teacher": "Tanár",
        "mid": "Évközi",
        "half": "Félévi",
        "end": "Év végi",
        "quarter": "Negyedéves",
        "level": "Szintfelmérő",
      };
  String cell(Object? v) {
    var s = (v ?? "").toString().replaceAll(RegExp(r'[\r\n]+'), ' ');
    // Text starting with = + - @ would be read as a formula by Excel.
    if (v is String && s.startsWith(RegExp(r'[=+\-@\t]'))) s = "'$s";
    return s.contains(RegExp(r'[;"]')) ? '"${s.replaceAll('"', '""')}"' : s;
  }

  String type(GradeType t) => switch (t) {
        GradeType.midYear => h["mid"]!,
        GradeType.halfYear => h["half"]!,
        GradeType.endYear => h["end"]!,
        GradeType.firstQ ||
        GradeType.secondQ ||
        GradeType.thirdQ ||
        GradeType.fourthQ =>
          h["quarter"] ?? "",
        GradeType.levelExam => h["level"] ?? "",
        _ => "",
      };

  String date(DateTime d) =>
      "${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')}.";

  final rows = grades.where((g) => g.type != GradeType.ghost).toList()
    ..sort((a, b) => a.date.compareTo(b.date));
  final out = StringBuffer('﻿');
  out.writeln([h["date"], h["subject"], h["grade"], h["weight"], h["type"],
          h["topic"], h["teacher"]]
      .map(cell)
      .join(';'));
  for (final g in rows) {
    final value = g.value.value > 0
        ? (g.value.percentage ? "${g.value.value}%" : "${g.value.value}")
        : g.value.valueName;
    out.writeln([
      date(g.date),
      g.subject.renamedTo ?? g.subject.name,
      value,
      g.value.weight,
      type(g.type),
      g.description,
      g.teacher.renamedTo ?? g.teacher.name,
    ].map(cell).join(';'));
  }
  return out.toString();
}
