import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/order_service.dart';
import 'package:washtag/features/orders/order_details_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  group('BB-STF003 / FN-004 claimed and finalized order details', () {
    testWidgets('claimed order shows notice and hides fee editing',
        (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await db.collection('orders').doc('claimed').set(
            orderData(
              token: List.filled(32, 'a').join(),
              orderNumber: 1001,
              status: 'claimed',
              priceFinal: true,
              paid: true,
              total: 175,
              estimatedTotal: 145,
            ),
          );
      final router = GoRouter(
        initialLocation: '/staff/orders/claimed',
        routes: [
          GoRoute(
            path: '/staff/orders/:id',
            builder: (context, state) =>
                OrderDetailsScreen(orderId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/staff/orders/:id/slip',
            builder: (context, state) =>
                const Scaffold(body: Text('Slip stub')),
          ),
          GoRoute(
            path: '/staff/orders/:id/fee',
            builder: (context, state) =>
                const Scaffold(body: Text('Fee stub')),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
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

      expect(find.text('This order was already claimed.'), findsOneWidget);
      expect(find.text('Final price'), findsOneWidget);
      expect(find.text('Paid (cash)'), findsOneWidget);
      expect(find.text('Add extra fee'), findsNothing);
      expect(find.text('Finalize price'), findsNothing);
    });
  });
}
