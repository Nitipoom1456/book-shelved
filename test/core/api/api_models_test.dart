import 'package:book_shelved/core/api/generated/exports.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an empty field is sent as null, never left out', () {
    expect(
      const AppleSignIn(
        idToken: 'token',
        authorizationCode: 'code',
        nonce: null,
      ).toJson(),
      {'idToken': 'token', 'authorizationCode': 'code', 'nonce': null},
    );
  });

  test('a session survives the trip to Dart and back', () {
    const json = {
      'accessToken': 'access',
      'expiresIn': 900,
      'refreshToken': 'refresh',
      'user': {
        'id': '0199f0a0-0000-7000-8000-000000000001',
        'providers': ['apple', 'google'],
      },
    };
    final session = Session.fromJson(json);
    expect(session.user.providers, SignInProvider.values);
    expect(session.toJson(), json);
  });

  test('times are sent in UTC with milliseconds', () {
    final bangkok = DateTime.parse('2026-12-22T16:30:00.120+07:00').toLocal();
    expect(Timestamp(bangkok).toJson(), '2026-12-22T09:30:00.120Z');
  });
}
