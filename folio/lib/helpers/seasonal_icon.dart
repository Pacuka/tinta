// Ünnepi ikonok: melyik ikon jár egy adott napra.
//
// Forrás: tinta-unnepi-ikonok/spec (1.4, 2026-11-22). Elsőbbség átfedésnél:
// 1 egynapos ünnep, 2 rövid időszak, 3 hosszú időszak, különben az alapikon.

/// Az alapikon azonosítója.
const String kDefaultIcon = 'alap';

/// Minden ünnepi ikon azonosítója (a natív oldalon ugyanezek a nevek).
const List<String> kSeasonalIcons = [
  'szulinap',
  'szilveszter',
  'tel',
  'valentin',
  'kokarda',
  'husvet',
  'ballagas',
  'froccs',
  'halloween',
  'karacsony',
  'fenyo',
];

/// Húsvétvasárnap (Meeus/Jones/Butcher), helyi éjfél.
DateTime easterSunday(int y) {
  final a = y % 19, b = y ~/ 100, c = y % 100, d = b ~/ 4, e = b % 4;
  final f = (b + 8) ~/ 25, g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4, k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final month = (h + l - 7 * m + 114) ~/ 31;
  final day = ((h + l - 7 * m + 114) % 31) + 1;
  return DateTime(y, month, day);
}

/// A két ballagási hét a tanév utolsó napjaiból.
///
/// [seniorsLastDay]: a végzősök utolsó tanítási napja (középiskolai
/// ballagás): annak a hétnek hétfőjétől vasárnapjáig.
/// [lastSchoolDay]: a tanév utolsó tanítási napja (általános iskolai
/// ballagás): annak a hétnek hétfőjétől magáig a napig.
List<(DateTime, DateTime)> graduationSpans(
    {DateTime? seniorsLastDay, DateTime? lastSchoolDay}) {
  DateTime monday(DateTime d) =>
      DateTime(d.year, d.month, d.day - (d.weekday - 1));
  return [
    if (seniorsLastDay != null)
      (
        monday(seniorsLastDay),
        DateTime(monday(seniorsLastDay).year, monday(seniorsLastDay).month,
            monday(seniorsLastDay).day + 6)
      ),
    if (lastSchoolDay != null)
      (
        monday(lastSchoolDay),
        DateTime(lastSchoolDay.year, lastSchoolDay.month, lastSchoolDay.day)
      ),
  ];
}

/// Beépített országos dátumok, ha a KRÉTA nem adja meg (tartalék).
List<(DateTime, DateTime)> fallbackGraduationSpans(int year) {
  switch (year) {
    case 2027:
      return graduationSpans(
          seniorsLastDay: DateTime(2027, 4, 30),
          lastSchoolDay: DateTime(2027, 6, 18));
    default:
      return const [];
  }
}

/// Születésnap-e [now] napja valamelyik [birthdays] szerint. Február 29-i
/// születésnap nem szökőévben február 28-án jár. Az ismeretlen dátumot (a
/// KRÉTA hiányzó adata: 0. év) kihagyjuk.
bool isBirthday(DateTime now, Iterable<DateTime> birthdays) {
  final leap = DateTime(now.year, 2, 29).month == 2;
  for (final b in birthdays) {
    if (b.year < 1900) continue;
    var m = b.month, d = b.day;
    if (m == 2 && d == 29 && !leap) d = 28;
    if (now.month == m && now.day == d) return true;
  }
  return false;
}

/// Melyik ikon jár [now] napjára. [graduation]: a ballagási hetek (ha
/// null, a beépített tartalék dátumok). [birthdays]: az összes belépett
/// fiók születésnapja (szülőnél a gyerekeké); ez minden ünnepet felülír.
String seasonalIconFor(DateTime now,
    {List<(DateTime, DateTime)>? graduation,
    Iterable<DateTime> birthdays = const []}) {
  final day = DateTime(now.year, now.month, now.day);
  final y = day.year;
  DateTime d(int m, int dd) => DateTime(y, m, dd);
  bool inSpan(DateTime a, DateTime b) => !day.isBefore(a) && !day.isAfter(b);

  // 0: a saját nap (vagy szülőnél a gyereké)
  if (isBirthday(day, birthdays)) return 'szulinap';

  // 1: egynapos ünnepek
  if (day == d(3, 15)) return 'kokarda';
  if (day == d(8, 20) || day == d(10, 23)) return 'froccs';

  // 2: rövid időszakok
  // újév: dec. 31. – jan. 1.
  if (day == d(12, 31) || day == d(1, 1)) return 'szilveszter';
  if (day == d(2, 14)) return 'valentin';
  final easter = easterSunday(y);
  if (inSpan(DateTime(y, easter.month, easter.day - 7),
      DateTime(y, easter.month, easter.day + 1))) {
    return 'husvet';
  }
  for (final (a, b) in graduation ?? fallbackGraduationSpans(y)) {
    if (inSpan(a, b)) return 'ballagas';
  }
  if (inSpan(d(10, 25), d(10, 31))) return 'halloween';

  // 3: hosszú időszakok
  // Mikulás-sapka dec. 4–6., karácsonyfa dec. 24–26., közben és utána tél
  // (2026-12-10)
  if (inSpan(d(12, 4), d(12, 6))) return 'karacsony';
  if (inSpan(d(12, 24), d(12, 26))) return 'fenyo';
  if (inSpan(d(12, 1), d(12, 31))) return 'tel';
  if (inSpan(d(1, 2), DateTime(y, 3, 0))) return 'tel'; // febr. utolsó napja

  return kDefaultIcon;
}
