import 'dart:convert';

/// Test builds only (`--dart-define=TINTA_WEAR_DEMO=true`, never in a
/// release): made-up timetable, grades and todos so the watch app can be
/// looked at on an emulator without a paired phone. Lessons are placed
/// around "now" so there is always a current and a next lesson.
const bool wearDemo = bool.fromEnvironment('TINTA_WEAR_DEMO');

class WearDemoData {
  WearDemoData(this.now);

  final DateTime now;

  static const _subjects = [
    ['Matematika', '101', 'Nagy Katalin'],
    ['Magyar nyelv', '203', 'Kovács Péter'],
    ['Angol nyelv', '102', 'Szabó Anna'],
    ['Fizika', '204', 'Varga László'],
    ['Biológia', '205', 'Fekete Gábor'],
    ['Történelem', '105', 'Tóth Éva'],
  ];

  int _ms(DateTime d) => d.millisecondsSinceEpoch;

  /// 45-minute lessons with 10-minute breaks; the second one is running now.
  String timetable() {
    final base = DateTime(now.year, now.month, now.day, now.hour, now.minute)
        .subtract(const Duration(minutes: 70));
    final out = <Map<String, Object>>[];
    for (var day = 0; day < 5; day++) {
      var t = base.add(Duration(days: day));
      for (var i = 0; i < _subjects.length; i++) {
        final s = _subjects[(i + day) % _subjects.length];
        final end = t.add(const Duration(minutes: 45));
        out.add({
          'id': 'demo-$day-$i',
          'subject': s[0],
          'room': s[1],
          'teacher': s[2],
          'start': _ms(t),
          'end': _ms(end),
          'lessonIndex': i + 1,
          'status': day == 0 && i == 4 ? 'substitution' : 'normal',
          'online': false,
          'hasHomework': i == 2,
          'hasExam': day == 1 && i == 0,
        });
        t = end.add(const Duration(minutes: 10));
      }
    }
    return jsonEncode(out);
  }

  String notifications() {
    Map<String, Object?> n(String id, String title, String body, String type,
            int? grade, Duration ago) =>
        {
          'id': id,
          'title': title,
          'body': body,
          'type': type,
          'gradeValue': grade,
          'timestamp': _ms(now.subtract(ago)),
          'lines': <String>[],
          'text': body,
        };
    return jsonEncode([
      n('demo-n1', 'Új jegy: Matematika', '5 · Függvények', 'grade', 5,
          const Duration(minutes: 12)),
      n('demo-n2', 'Új jegy: Fizika', '4 · Mechanika', 'grade', 4,
          const Duration(hours: 3)),
      n('demo-n3', 'Új üzenet', 'Szülői értekezlet csütörtökön', 'message',
          null, const Duration(hours: 20)),
    ]);
  }

  String extras() {
    Map<String, Object> todo(String id, String type, String subject,
            int days, String title) =>
        {
          'id': id,
          'type': type,
          'subject': subject,
          'due': _ms(now.add(Duration(days: days))),
          'title': title,
          'lines': <String>[],
          'text': title,
        };
    return jsonEncode({
      'average': 4.38,
      'todos': [
        todo('demo-t1', 'homework', 'Angol nyelv', 1, 'Workbook 42. oldal'),
        todo('demo-t2', 'exam', 'Matematika', 2, 'Témazáró'),
        todo('demo-t3', 'homework', 'Biológia', 4, 'Sejtek – vázlat'),
      ],
    });
  }
}
