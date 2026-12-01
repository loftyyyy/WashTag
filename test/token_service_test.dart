import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/services/token_service.dart';

void main() {
  test('tokens are 32 lowercase hex characters', () {
    final service = TrackingTokenService(random: Random(7));
    for (var i = 0; i < 20; i++) {
      final token = service.generate();
      expect(token, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(TrackingTokenService.isValid(token), isTrue);
    }
  });

  test('secure random tokens are unique', () {
    final service = TrackingTokenService();
    final tokens = {for (var i = 0; i < 200; i++) service.generate()};
    expect(tokens.length, 200);
  });

  test('extracts token from tracking URL', () {
    final token = TrackingTokenService(random: Random(1)).generate();
    expect(
      TrackingTokenService.extractToken('https://washtag.app/t/$token'),
      token,
    );
    expect(
      TrackingTokenService.extractToken('https://washtag.app/t/$token/'),
      token,
    );
    expect(TrackingTokenService.extractToken('$token '), token);
    expect(TrackingTokenService.extractToken(token.toUpperCase()), token);
  });

  test('rejects unrelated values and order numbers', () {
    expect(TrackingTokenService.extractToken('https://washtag.app/t/1001'), isNull);
    expect(TrackingTokenService.extractToken('hello'), isNull);
    expect(TrackingTokenService.extractToken(''), isNull);
    expect(TrackingTokenService.isValid('not-a-token'), isFalse);
  });
}
