import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/home_widget_helper.dart';
import 'package:folio_kreta_api/models/school_calendar.dart';

void main() {
  SchoolCalendarItem item(String type, DateTime first, DateTime last) =>
      SchoolCalendarItem(type: type, title: type, first: first, last: last);
  List breaks(List<SchoolCalendarItem> items, DateTime now) =>
      jsonDecode(HomeWidgetHelper.breaksJson(items, now: now)) as List;

  test('the running break, with the first school day after it', () {
    final b = breaks([
      item('oszi_szunet', DateTime(2026, 10, 23), DateTime(2026, 11, 1)),
      item('teli_szunet', DateTime(2026, 12, 21), DateTime(2027, 1, 3)),
      item('elso_felev_vege', DateTime(2027, 1, 22), DateTime(2027, 1, 22)),
    ], DateTime(2026, 12, 23, 15));
    expect(b.single['title'], 'teli_szunet');
    expect(b.single['emoji'], '🎄');
    expect(b.single['end'], DateTime(2027, 1, 4).millisecondsSinceEpoch);
    expect(b.single['back'], DateTime(2027, 1, 4).millisecondsSinceEpoch);
  });

  test('a day off on Friday: back after the weekend and the holiday', () {
    final b = breaks([
      item('szabadnap_igazgatoi_hataskorben_', DateTime(2026, 11, 13),
          DateTime(2026, 11, 13)),
      item('unnepnap', DateTime(2026, 11, 16), DateTime(2026, 11, 16)),
    ], DateTime(2026, 11, 13));
    expect(b.first['end'], DateTime(2026, 11, 14).millisecondsSinceEpoch);
    expect(b.first['back'], DateTime(2026, 11, 17).millisecondsSinceEpoch);
  });
}
