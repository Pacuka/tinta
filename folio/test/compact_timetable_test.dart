import 'package:flutter_test/flutter_test.dart';
import 'package:folio_mobile_ui/pages/timetable/timetable_page.dart';

void main() {
  test('9 óra szünetekkel is kifér görgetés nélkül', () {
    // iPhone: kb. 520 pont az órarendnek, 8 szünetsor
    final h = compactSlotHeight(
        available: 520, lessons: 9, breakRows: 8, breakRowHeight: 22);
    expect(h, isNotNull);
    expect(h! * 9 + 8 * 22, closeTo(520, 0.001));
  });

  test('kevés óránál nagyobbak az órák, de nem végtelenül', () {
    expect(compactSlotHeight(
            available: 520, lessons: 4, breakRows: 0, breakRowHeight: 22),
        130);
    expect(compactSlotHeight(
            available: 520, lessons: 1, breakRows: 0, breakRowHeight: 22),
        160);
  });

  test('ha egy sor sem férne ki, marad a görgetés', () {
    expect(
        compactSlotHeight(
            available: 300, lessons: 10, breakRows: 9, breakRowHeight: 22),
        isNull);
    expect(
        compactSlotHeight(
            available: 300, lessons: 0, breakRows: 0, breakRowHeight: 22),
        isNull);
  });
}
