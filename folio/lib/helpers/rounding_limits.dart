/// From which average each mark is given: [cents] holds the limits of 2, 3,
/// 4 and 5 in hundredths, e.g. 467 for "5 from 4,67".
class RoundingLimits {
  const RoundingLimits._(this.cents);

  final List<int> cents;

  static const marks = [2, 3, 4, 5];

  /// The old single setting for every mark, in tenths: 5 = x,50; 5.1 = x,51.
  factory RoundingLimits.uniform(num tenths) => RoundingLimits._(
      [for (final m in marks) (m - 1) * 100 + (tenths * 10).round()]);

  /// Null if a limit is outside its mark, see [valid].
  static RoundingLimits? of(List<int> cents) =>
      cents.length == marks.length &&
              [for (final (i, c) in cents.indexed) valid(marks[i], c)]
                  .every((ok) => ok)
          ? RoundingLimits._(List.unmodifiable(cents))
          : null;

  /// A 5 can start anywhere above 4,00, at the latest at 5,00.
  static bool valid(int mark, int cents) =>
      cents > (mark - 1) * 100 && cents <= mark * 100;

  /// What is stored: "1.50;2.50;3.50;4.67", or the older "5.10". Missing or
  /// broken: null, so the general setting counts.
  static RoundingLimits? parse(Object? raw) {
    final text = '${raw ?? ''}';
    if (text.contains(';')) {
      final v = [for (final p in text.split(';')) double.tryParse(p)];
      if (v.any((d) => d == null || !d.isFinite)) return null;
      return of([for (final d in v) (d! * 100).round()]);
    }
    final v = double.tryParse(text);
    if (v == null || v.isNaN || v < 0.1 || v > 9.9) return null;
    return RoundingLimits.uniform(v);
  }

  /// The same for every mark is written the old way, older versions read it.
  String encode() {
    final fraction = cents.first - 100;
    final same = fraction < 100 &&
        [for (final (i, c) in cents.indexed) c - (marks[i] - 1) * 100]
            .every((f) => f == fraction);
    return same
        ? (fraction / 10).toStringAsFixed(2)
        : [for (final c in cents) (c / 100).toStringAsFixed(2)].join(';');
  }

  /// For versions that know a single limit only: the one of the 5.
  int get tenths => ((cents.last - 400) / 10).round().clamp(1, 9);

  /// The mark for [average], at least 1; 0 if there is no grade.
  int mark(double average) {
    if (average <= 0) return 0;
    var mark = 1;
    for (final (i, c) in cents.indexed) {
      // 4.51 may be stored as 4.50999…
      if (average + 1e-9 >= c / 100) mark = marks[i];
    }
    return mark;
  }

  @override
  bool operator ==(Object other) =>
      other is RoundingLimits && other.cents.join() == cents.join();

  @override
  int get hashCode => cents.join().hashCode;
}
