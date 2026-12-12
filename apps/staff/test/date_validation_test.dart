import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/utils/date_validation.dart';

void main() {
  test('past and equal timestamps are not valid pickups', () {
    final now = DateTime(2026, 12, 2, 10, 0);
    expect(isPastPickup(now.subtract(const Duration(minutes: 1)), now: now),
        isTrue);
    expect(isPastPickup(now, now: now), isTrue);
    expect(isPastPickup(now.add(const Duration(minutes: 1)), now: now), isFalse);
  });
}
