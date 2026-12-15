import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/bug_report.dart';

void main() {
  test('report text: room for the description, then the phone details', () {
    final t = bugReportText(
        appVersion: "1.8.1",
        build: "15",
        device: "Xiaomi 22101316G",
        os: "Android 16",
        hasLog: true);
    expect(t, startsWith("Mi történt?"));
    expect(t, contains("Tinta 1.8.1 (15)"));
    expect(t, contains("Xiaomi 22101316G, Android 16"));
    expect(t, contains("hello@tintaapp.hu"));
    expect(t, contains("tinta-token-naplo.txt"));
  });

  test('no log file: says nothing about an attachment', () {
    final t = bugReportText(
        appVersion: "1.8.1",
        build: "15",
        device: "iPhone",
        os: "iOS 18",
        hasLog: false);
    expect(t, isNot(contains("tinta-token-naplo.txt")));
  });

  test('subject carries the version', () {
    expect(bugReportSubject("1.8.1"), "Tinta hibabejelentés (1.8.1)");
  });
}
