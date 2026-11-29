import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio_wear/demo/wear_demo.dart';
import 'package:folio_wear/models/wear_extras.dart';
import 'package:folio_wear/models/wear_lesson.dart';
import 'package:folio_wear/models/wear_notification.dart';

void main() {
  final now = DateTime(2026, 11, 30, 10, 0);
  final d = WearDemoData(now);

  test('demo is off unless the build asks for it', () {
    expect(wearDemo, isFalse);
  });

  test('demo timetable parses and has a current and a next lesson', () {
    final lessons = (jsonDecode(d.timetable()) as List)
        .map((e) => WearLesson.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    expect(lessons.length, 30);
    expect(lessons.where((l) => l.isActiveAt(now)).length, 1);
    expect(lessons.any((l) => l.start.isAfter(now)), isTrue);
  });

  test('demo notifications and extras parse', () {
    final n = (jsonDecode(d.notifications()) as List)
        .map((e) => WearNotification.fromJson(Map<String, dynamic>.from(e as Map)));
    expect(n.first.gradeValue, 5);
    final x = WearExtras.tryParse(d.extras());
    expect(x, isNotNull);
    expect(x!.average, 4.38);
    expect(x.todos.length, 3);
  });
}
