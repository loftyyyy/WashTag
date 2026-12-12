import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/inventory_service.dart';
import 'package:washtag/core/services/order_service.dart';
import 'package:washtag/core/services/settings_service.dart';
import 'package:washtag/features/orders/new_order_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  group('BB-STF002 New order load calculation and QR slip', () {
    testWidgets('8 kg shows 2 loads and ₱270, then creates and opens slip',
        (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await seedSettings(db);
      await seedInventory(db);
      final router = GoRouter(
        initialLocation: '/staff/new',
        routes: [
          GoRoute(
            path: '/staff/new',
            builder: (context, state) => const NewOrderScreen(),
          ),
          GoRoute(
            path: '/staff/orders/:id/slip',
            builder: (context, state) =>
                const Scaffold(body: Text('Slip stub')),
          ),
          GoRoute(
            path: '/staff/orders',
            builder: (context, state) =>
                const Scaffold(body: Text('Orders stub')),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth()),
            Provider<SettingsProvider>.value(value: mockSettings()),
            Provider<InventoryService>.value(
              value: InventoryService(firestore: db),
            ),
            Provider<OrderService>.value(
              value: OrderService(firestore: db),
            ),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const Key('weightField')), '8');
      await tester.pump();
      expect(find.text('2 loads'), findsOneWidget);
      expect(find.text('Wash (2 loads)'), findsOneWidget);
      expect(find.text('₱270'), findsWidgets);

      await tester.enterText(
        find.byKey(const Key('customerNameField')),
        'Maria Santos',
      );
      await tester.enterText(
        find.byKey(const Key('customerPhoneField')),
        '09171234521',
      );
      await tester.ensureVisible(find.text('Create order and QR slip'));
      await tester.tap(find.text('Create order and QR slip'));
      await tester.pumpAndSettle();

      expect(find.text('Slip stub'), findsOneWidget);
      final orders = await db.collection('orders').get();
      expect(orders.docs, hasLength(1));
      expect(orders.docs.single.data()['loads'], 2);
      expect(orders.docs.single.data()['estimatedTotal'], 270);
    });
  });
}
