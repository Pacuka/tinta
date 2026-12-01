import 'package:flutter_test/flutter_test.dart';
import 'package:folio/helpers/token_log.dart';

void main() {
  test('fingerprint: short, stable, never the token itself', () {
    final fp = TokenLog.fingerprint("secret-refresh-token");
    expect(fp.length, 6);
    expect(fp, TokenLog.fingerprint("secret-refresh-token"));
    expect(fp, isNot(TokenLog.fingerprint("other-token")));
    expect("secret-refresh-token".contains(fp), isFalse);
  });

  test('missing token', () {
    expect(TokenLog.fingerprint(null), "-");
    expect(TokenLog.fingerprint(""), "-");
  });

  test('one line per event', () {
    final l = TokenLog.line(DateTime(2026, 12, 1, 19, 30), "hatter",
        "frissites", {"kuldott": "abc123", "eredmeny": "ok"});
    expect(l, startsWith("2026-12-01T19:30:00.000 hatter pid"));
    expect(l, endsWith(" frissites kuldott=abc123 eredmeny=ok"));
    expect(l.contains("\n"), isFalse);
  });
}
