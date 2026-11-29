import 'package:flutter_test/flutter_test.dart';
import 'package:folio_kreta_api/models/justification.dart';
import 'package:folio_kreta_api/providers/case_provider.dart';

void main() {
  // Real KRÉTA (2026-11-29): closed cases in the list (isLezartakIs=true)
  // come without igazolasTipus and dates, only bekuldesDatum.
  test('closed case from the list keeps the sent date', () {
    final c = JustificationCase.fromJson({
      "azonosito": "1",
      "bekuldesDatum": "2023-11-16T18:44:00Z",
      "tipusKod": "TMGI",
      "statusz": {"kod": "LEZART", "nev": "Lezárt"},
    });
    expect(c.start, isNull);
    expect(c.sent, isNotNull);
    expect(c.hasPeriod, isFalse);
  });

  test('decision reason is plain text, not HTML', () {
    final d = Decision.fromJson({
      "dontes": {"kod": "ELFOGADVA", "nev": "Kérelem elfogadva"},
      "dontesSzovege": "Tudomásul veszem",
      "indoklas": "<p>Tudomásul veszem</p>",
    });
    expect(d.reason, "Tudomásul veszem");
  });

  test('plainText', () {
    expect(plainText("<p>A&nbsp;b &amp; c</p><p>d</p>"), "A b & c\nd");
    expect(plainText("  "), "–");
    expect(plainText(null), "–");
    expect(plainText("x<br>y"), "x\ny");
  });

  test('closed cases without dates are sorted by sent date, newest first', () {
    Map c(String id, String sent) => {
          "azonosito": id,
          "bekuldesDatum": sent,
          "statusz": {"kod": "LEZART"}
        };
    final r = interpretLoad([], [], {}, [
      c("old", "2023-11-16T18:44:00Z"),
      c("new", "2026-01-24T10:00:00Z"),
      c("mid", "2024-12-11T10:00:00Z"),
    ]);
    expect(r.cases.map((e) => e.id), ["new", "mid", "old"]);
  });
}
