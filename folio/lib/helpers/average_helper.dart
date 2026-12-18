import 'package:folio_kreta_api/models/grade.dart';

class AverageHelper {
  static double averageEvals(List<Grade> grades, {bool finalAvg = false}) {
    double average = 0.0;

    List<String> ignoreInFinal = ["5,SzorgalomErtek", "4,MagatartasErtek"];

    if (finalAvg) {
      grades.removeWhere((e) =>
          (e.value.value == 0) || (ignoreInFinal.contains(e.gradeType?.id)));
    }

    for (var e in grades) {
      average += e.value.value * ((finalAvg ? 100 : e.value.weight) / 100);
    }

    average = average /
        grades
            .map((e) => (finalAvg ? 100 : e.value.weight) / 100)
            .fold(0.0, (a, b) => a + b);

    return average.isNaN ? 0.0 : average;
  }

  /// A kerekítési határ törtrésze (0,01–0,99): ha az átlag tört része eléri,
  /// felfelé kerekít. [customRounding]: a tárgy saját szabálya, [defaultRounding]:
  /// a globális beállítás; mindkettő tizedekben (5 = 0,50; 5.1 = 0,51).
  static double roundingThreshold(double? customRounding, num defaultRounding) =>
      (customRounding ?? defaultRounding) / 10;

  /// Az átlagból kerekített jegy a [threshold] határ szerint, pl. 0,51-nél
  /// 4,51 → 5, de 4,50 → 4; 0,7-nél 2,70 → 3. Legalább 1; 0 vagy kisebb
  /// átlag (nincs jegy): 0.
  static int roundAverage(double average, double threshold) {
    if (average <= 0) return 0;
    final base = average.floor();
    // lebegőpontos maradék: 4.51 - 4 = 0.50999…, az is érje el a 0,51-et
    final up = average - base + 1e-9 >= threshold;
    final mark = up ? base + 1 : base;
    return mark < 1 ? 1 : mark;
  }

  /// Egyéni kerekítés a tárolt (szöveges) értékből, tizedekben. Hiányzó vagy
  /// érvénytelen érték: null, vagyis a tárgy a globális beállítást követi.
  static double? parseCustomRounding(Object? raw) {
    final v = raw is num ? raw.toDouble() : double.tryParse('${raw ?? ''}');
    if (v == null || v.isNaN || v < 0.1 || v > 9.9) return null;
    return v;
  }
}
