import 'dart:math';

/// Tracking tokens are 128-bit values rendered as 32 lowercase hex chars.
class TrackingTokenService {
  TrackingTokenService({Random? random}) : _random = random ?? Random.secure();

  final Random _random;
  static final RegExp _tokenPattern = RegExp(r'^[0-9a-f]{32}$');

  String generate() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    return bytes
        .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
        .join();
  }

  static bool isValid(String token) => _tokenPattern.hasMatch(token);

  /// Accepts `https://washtag.app/t/<token>` or a bare 32-char hex token.
  static String? extractToken(String raw) {
    final value = raw.trim();
    if (isValid(value.toLowerCase())) return value.toLowerCase();
    final uri = Uri.tryParse(value);
    if (uri == null) return null;
    final segments = uri.pathSegments.where((part) => part.isNotEmpty).toList();
    for (var i = 0; i < segments.length; i++) {
      final segment = segments[i].toLowerCase();
      if (isValid(segment)) return segment;
      if (segment == 't' && i + 1 < segments.length) {
        final next = segments[i + 1].toLowerCase();
        if (isValid(next)) return next;
      }
    }
    return null;
  }

  static String trackingUrl(String token) => 'https://washtag.app/t/$token';
}
