import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:washtag/core/services/order_service.dart';
import 'package:washtag/core/services/settings_service.dart';
import 'package:washtag/features/orders/qr_slip_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  group('BB-STF002 / FN-001 QR claim slip', () {
    testWidgets('renders order, QR code, print and share actions',
        (tester) async {
      final db = FakeFirebaseFirestore();
      await db.collection('orders').doc('order-1').set(
            orderData(orderNumber: 1001, customerName: 'Maria Santos'),
          );
      await seedSettings(db);

      await pumpScreen(
        tester,
        const QrSlipScreen(orderId: 'order-1'),
        providers: [
          Provider<SettingsProvider>.value(value: mockSettings()),
          Provider<OrderService>.value(
            value: OrderService(firestore: db),
          ),
        ],
      );

      expect(find.text('Order #1001'), findsOneWidget);
      expect(find.text('Maria Santos'), findsOneWidget);
      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text('Print slip'), findsOneWidget);
      expect(find.text('Share as image'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    });
  });
}
