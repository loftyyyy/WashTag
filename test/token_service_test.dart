import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/services/token_service.dart';
import 'package:washtag/core/utils/token_parser.dart';

const _token = '0123456789abcdef0123456789abcdef';

void main() {
  test('tokens are 32 lowercase hex characters', () {
    final service = TrackingTokenService(random: Random(7));
    for (var i = 0; i < 20; i++) {
      final token = service.generate();
      expect(token, matches(RegExp(r'^[0-9a-f]{32}$')));
      expect(isValidTrackingToken(token), isTrue);
    }
  });

  test('secure random tokens are unique', () {
    final service = TrackingTokenService();
    final tokens = {for (var i = 0; i < 200; i++) service.generate()};
    expect(tokens.length, 200);
  });

  test('extracts token from full URL', () {
    expect(extractTrackingToken('https://washtag.app/t/$_token'), _token);
  });

  test('accepts trailing slash and query string', () {
    expect(extractTrackingToken('https://washtag.app/t/$_token/'), _token);
    expect(
      extractTrackingToken('https://washtag.app/t/$_token?utm=slip'),
      _token,
    );
  });

  test('accepts bare token, uppercase token, and surrounding spaces', () {
    expect(extractTrackingToken(_token), _token);
    expect(extractTrackingToken(_token.toUpperCase()), _token);
    expect(extractTrackingToken('  ${_token.toUpperCase()}  '), _token);
  });

  test('rejects empty and unrelated values', () {
    expect(extractTrackingToken(''), isNull);
    expect(extractTrackingToken('   '), isNull);
    expect(extractTrackingToken('hello'), isNull);
    expect(extractTrackingToken('https://washtag.app/t/1001'), isNull);
  });

  test('rejects another domain and wrong-length token', () {
    expect(
      extractTrackingToken('https://evil.example/t/$_token'),
      isNull,
    );
    expect(
      extractTrackingToken('https://washtag.app/t/abc123'),
      isNull,
    );
    expect(
      extractTrackingToken('https://washtag.app/t/${_token}x'),
      isNull,
    );
    expect(isValidTrackingToken('not-a-token'), isFalse);
  });
}
