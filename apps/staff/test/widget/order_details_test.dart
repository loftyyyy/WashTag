import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
    testWidgets('claimed order shows notice and hides fee editing', (
      tester,
    ) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await db
          .collection('orders')
          .doc('claimed')
          .set(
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
            builder: (context, state) => const Scaffold(body: Text('Fee stub')),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            Provider<OrderService>.value(value: OrderService(firestore: db)),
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

    testWidgets('marking paid asks for confirmation first', (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await db
          .collection('orders')
          .doc('unpaid')
          .set(
            orderData(
              token: List.filled(32, 'a').join(),
              orderNumber: 1002,
              status: 'ready',
              priceFinal: true,
              paid: false,
              total: 175,
              estimatedTotal: 145,
            ),
          );
      final router = GoRouter(
        initialLocation: '/staff/orders/unpaid',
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
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            Provider<OrderService>.value(value: OrderService(firestore: db)),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Mark as paid (cash)'));
      await tester.tap(find.text('Mark as paid (cash)'));
      await tester.pumpAndSettle();
      expect(find.text('Record cash payment?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      final stillUnpaid = await db.collection('orders').doc('unpaid').get();
      expect(stillUnpaid.data()!['paymentStatus'], 'unpaid');

      await tester.ensureVisible(find.text('Mark as paid (cash)'));
      await tester.tap(find.text('Mark as paid (cash)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mark as paid'));
      await tester.pumpAndSettle();
      final paid = await db.collection('orders').doc('unpaid').get();
      expect(paid.data()!['paymentStatus'], 'paid');
    });

    testWidgets('call customer reports a dialer launch failure', (
      tester,
    ) async {
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => false);
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null),
      );
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await db
          .collection('orders')
          .doc('call')
          .set(
            orderData(
              token: List.filled(32, 'a').join(),
              orderNumber: 1003,
              status: 'ready',
              priceFinal: true,
              paid: true,
              total: 175,
              estimatedTotal: 145,
            ),
          );
      final router = GoRouter(
        initialLocation: '/staff/orders/call',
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
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            Provider<OrderService>.value(value: OrderService(firestore: db)),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Call customer'));
      await tester.tap(find.text('Call customer'));
      await tester.pumpAndSettle();
      expect(find.text('Could not open the dialer.'), findsOneWidget);
    });
  });
}
