import 'package:folio_kreta_api/models/grade.dart';

/// Az ötösök sorozata: hány ötös jött egymás után a legutóbbi nem ötös óta
/// ([fives]), és ezek hány különböző napon születtek ([days]). A kettő együtt
/// mondja meg, mekkora a sorozat: 8 ötös 5 napon át.
class GradeStreak {
  const GradeStreak({this.fives = 0, this.days = 0});

  static const none = GradeStreak();

  final int fives;
  final int days;

  /// Egy ötös még nem sorozat.
  bool get isActive => fives > 1;

  /// A sorozat a legújabb jegytől visszafelé, a beírás ideje szerint.
  /// Csak az évközi, 1–5-ös jegyek számítanak: a szöveges és százalékos
  /// értékelés nem szakítja meg (és nem is növeli), a félévi/év végi jegy
  /// sem, mert az nem új dolgozat, csak összegzés.
  factory GradeStreak.of(Iterable<Grade> grades) {
    final counted = grades
        .where((g) =>
            g.type == GradeType.midYear &&
            !g.value.percentage &&
            g.value.value >= 1 &&
            g.value.value <= 5)
        .toList()
      ..sort((a, b) {
        final byWrite = b.writeDate.compareTo(a.writeDate);
        return byWrite != 0 ? byWrite : b.date.compareTo(a.date);
      });

    final days = <DateTime>{};
    var fives = 0;
    for (final g in counted) {
      if (g.value.value != 5) break;
      fives++;
      days.add(DateTime(g.date.year, g.date.month, g.date.day));
    }
    return GradeStreak(fives: fives, days: days.length);
  }

  @override
  bool operator ==(Object other) =>
      other is GradeStreak && other.fives == fives && other.days == days;

  @override
  int get hashCode => Object.hash(fives, days);

  @override
  String toString() => 'GradeStreak($fives ötös, $days nap)';
}
