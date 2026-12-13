import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:i18n_extension/i18n_extension.dart';
import 'package:folio/api/providers/live_card_provider.dart';

void main() {
  String t(LiveCardState s, int n) => LiveCardProvider.remainingText(s, n);
  setUp(() => I18n.define(const Locale("hu", "HU")));

  test('before the first lesson it says how many lessons the day has', () {
    expect(t(LiveCardState.morning, 6), 'Ma 6 órád lesz');
    expect(t(LiveCardState.afternoon, 1), 'Ma 1 órád lesz');
    expect(t(LiveCardState.night, 0), '');
  });

  test('during a lesson it counts the lessons after this one', () {
    expect(t(LiveCardState.duringLesson, 3), 'Ezután még 3 óra');
    // 1 left: the "next lesson" line already says it; 0: "last lesson" line
    expect(t(LiveCardState.duringLesson, 1), '');
    expect(t(LiveCardState.duringLesson, 0), '');
  });

  test('during a break it counts the lessons still to come', () {
    expect(t(LiveCardState.duringBreak, 4), 'Még 4 óra van hátra');
    expect(t(LiveCardState.duringBreak, 1), '');
  });

  test('nothing in other states', () {
    expect(t(LiveCardState.empty, 5), '');
    expect(t(LiveCardState.summary, 5), '');
  });

  test('English and German too', () {
    I18n.define(const Locale("en", "US"));
    expect(t(LiveCardState.duringBreak, 4), '4 lessons left');
    I18n.define(const Locale("de", "DE"));
    expect(t(LiveCardState.morning, 6), 'Heute 6 Stunden');
  });
}
