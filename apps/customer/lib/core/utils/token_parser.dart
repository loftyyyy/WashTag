final RegExp _tokenPattern = RegExp(r'^[0-9a-f]{32}$');

/// True when [value] is a normalized 32-character lowercase hex token.
bool isValidTrackingToken(String value) => _tokenPattern.hasMatch(value);

/// Extracts a tracking token from a claim-slip QR value.
///
/// Accepts `https://washtag.app/t/<token>` or a bare 32-char hex token.
/// Trims whitespace and normalizes case. Returns null for other domains,
/// wrong-length tokens, and unrelated text.
String? extractTrackingToken(String raw) {
  final value = raw.trim();
  if (value.isEmpty) return null;
  final lower = value.toLowerCase();
  if (isValidTrackingToken(lower)) return lower;

  final uri = Uri.tryParse(value);
  if (uri == null || uri.host.toLowerCase() != 'washtag.app') return null;
  final segments = uri.pathSegments
      .where((part) => part.isNotEmpty)
      .toList(growable: false);
  if (segments.length < 2 || segments.first.toLowerCase() != 't') return null;
  final token = segments[1].toLowerCase();
  return isValidTrackingToken(token) ? token : null;
}
