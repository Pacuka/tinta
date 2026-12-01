import 'package:flutter_test/flutter_test.dart';
import 'package:folio_kreta_api/client/client.dart';

void main() {
  test('new access token: success', () {
    expect(refreshResult({"access_token": "a", "expires_in": 1800}),
        'success');
  });

  test('KRÉTA rejected the refresh token: expired, user must log in again',
      () {
    expect(refreshResult({"error": "invalid_grant"}), 'refresh_token_expired');
  });

  test('any other error is not a success', () {
    expect(refreshResult({"error": "server_error"}), isNull);
    expect(refreshResult({"error": "invalid_client"}), isNull);
  });

  test('a response without a token is not a success', () {
    expect(refreshResult({}), isNull);
    expect(refreshResult({"refresh_token": "r"}), isNull);
  });

  test('no response (offline, timeout): unknown, not expired', () {
    expect(refreshResult(null), isNull);
  });

  group('background run refreshed first (KRÉTA rotates the refresh token)', () {
    test('stored token is newer than the rejected one: retry with it', () {
      expect(newerRefreshToken(sent: "old", stored: "new"), "new");
    });

    test('same token stored: really expired, no retry', () {
      expect(newerRefreshToken(sent: "old", stored: "old"), isNull);
    });

    test('nothing stored: no retry', () {
      expect(newerRefreshToken(sent: "old", stored: null), isNull);
      expect(newerRefreshToken(sent: "old", stored: ""), isNull);
    });
  });
}
