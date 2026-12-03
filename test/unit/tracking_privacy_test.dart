import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/models/tracking_order.dart';

import '../helpers/fixtures.dart';

const requirement = 'WB-CUST001 / NFN-001';

void main() {
  group('$requirement public tracking privacy', () {
    test('public model exposes only minimal customer fields', () {
      final tracking = TrackingOrder.fromMap({
        ...trackingData(status: 'washing'),
        'customerName': 'Maria Santos',
        'customerPhone': '09171234521',
      });

      expect(tracking.firstName, 'Maria');
      expect(tracking.maskedPhone, '09XX-XXX-**21');
      expect(tracking.status.name, 'washing');
      expect(tracking.total, 145);
      expect(tracking.paymentNote, 'cash_at_pickup');
      expect(tracking.toString(), isNot(contains('09171234521')));
    });

    test('expired public tracking is detected', () {
      final tracking = TrackingOrder.fromMap({
        ...trackingData(),
        'expiresAt': Timestamp.fromDate(
          DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      });
      expect(tracking.isExpired, isTrue);
    });
  });
}
