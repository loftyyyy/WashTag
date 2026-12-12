import 'dart:math';

/// Generates 128-bit tracking tokens rendered as 32 lowercase hex chars.
class TrackingTokenService {
  TrackingTokenService({Random? random}) : _random = random ?? Random.secure();

  final Random _random;

  String generate() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  static String trackingUrl(String token) => 'https://washtag.app/t/$token';
}
