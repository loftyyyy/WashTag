import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/order_service.dart';
import 'package:washtag/features/orders/orders_list_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  group('FN-004 / NFN-003 order list filtering', () {
    late FakeFirebaseFirestore db;
    late OrderService service;

    setUp(() async {
      db = FakeFirebaseFirestore();
      await db
          .collection('orders')
          .doc('washing')
          .set(
            orderData(
              token: List.filled(32, 'a').join(),
              orderNumber: 1001,
              customerName: 'Washing One',
              status: 'washing',
              total: 145,
              estimatedTotal: 145,
            ),
          );
      await db
          .collection('orders')
          .doc('ready')
          .set(
            orderData(
              token: List.filled(32, 'b').join(),
              orderNumber: 1002,
              customerName: 'Ready Two',
              status: 'ready',
              paid: true,
              priceFinal: true,
              total: 175,
              estimatedTotal: 145,
            ),
          );
      await db
          .collection('orders')
          .doc('received')
          .set(
            orderData(
              token: List.filled(32, 'c').join(),
              orderNumber: 1003,
              customerName: 'Received Three',
              status: 'received',
              total: 145,
              estimatedTotal: 145,
            ),
          );
      service = OrderService(firestore: db);
    });

    Future<void> pumpOrders(WidgetTester tester) async {
      final router = GoRouter(
        initialLocation: '/staff/orders',
        routes: [
          GoRoute(
            path: '/staff/orders',
            builder: (context, state) => const OrdersListScreen(),
          ),
          GoRoute(
            path: '/staff/orders/:id',
            builder: (context, state) =>
                const Scaffold(body: Text('Details stub')),
          ),
          GoRoute(
            path: '/staff/new',
            builder: (context, state) => const Scaffold(body: Text('New stub')),
          ),
          GoRoute(
            path: '/staff/summary',
            builder: (context, state) =>
                const Scaffold(body: Text('Summary stub')),
          ),
          GoRoute(
            path: '/staff/scan',
            builder: (context, state) =>
                const Scaffold(body: Text('Scan stub')),
          ),
        ],
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth()),
            Provider<OrderService>.value(value: service),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    test('watchOrders keeps older unpaid orders past the recent 200', () async {
      final now = DateTime.now();
      final batch = db.batch();
      for (var i = 0; i < 200; i++) {
        batch.set(
          db.collection('orders').doc('recent-$i'),
          orderData(
            token: i.toRadixString(16).padLeft(32, '0'),
            orderNumber: 2000 + i,
            status: 'claimed',
            priceFinal: true,
            paid: true,
            createdAt: now.add(Duration(milliseconds: i)),
          ),
        );
      }
      batch.set(
        db.collection('orders').doc('older-unpaid'),
        orderData(
          token: List.filled(32, 'd').join(),
          orderNumber: 1500,
          status: 'drying',
          createdAt: now.subtract(const Duration(days: 10)),
        ),
      );
      await batch.commit();

      final orders = await service.watchOrders().first;

      expect(orders, hasLength(204));
      expect(orders.where((order) => order.id == 'older-unpaid'), hasLength(1));
    });

    testWidgets('next status asks for confirmation before updating', (
      tester,
    ) async {
      usePhoneSurface(tester);
      await pumpOrders(tester);

      await tester.tap(find.text('Start washing'));
      await tester.pumpAndSettle();
      expect(find.text('Move order #1003 to Washing?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      final unchanged = await db.collection('orders').doc('received').get();
      expect(unchanged.data()!['status'], 'received');

      await tester.tap(find.text('Start washing'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Move to Washing'));
      await tester.pumpAndSettle();
      final updated = await db.collection('orders').doc('received').get();
      expect(updated.data()!['status'], 'washing');
    });

    testWidgets('order id and customer name share a baseline', (tester) async {
      usePhoneSurface(tester);
      await pumpOrders(tester);

      for (final id in ['#1001', '#1003']) {
        final rows = tester.widgetList<Row>(
          find.ancestor(of: find.text(id), matching: find.byType(Row)),
        );
        expect(
          rows.any(
            (row) =>
                row.crossAxisAlignment == CrossAxisAlignment.baseline &&
                row.textBaseline == TextBaseline.alphabetic,
          ),
          isTrue,
        );
      }
    });

    testWidgets('All, Washing, Ready and Unpaid filters show matching orders', (
      tester,
    ) async {
      usePhoneSurface(tester);
      await pumpOrders(tester);
      expect(find.text('Washing One'), findsOneWidget);
      expect(find.text('Ready Two'), findsOneWidget);
      expect(find.text('Received Three'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Washing'));
      await tester.pumpAndSettle();
      expect(find.text('Washing One'), findsOneWidget);
      expect(find.text('Ready Two'), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Ready'));
      await tester.pumpAndSettle();
      expect(find.text('Ready Two'), findsOneWidget);
      expect(find.text('Received Three'), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Unpaid'));
      await tester.pumpAndSettle();
      expect(find.text('Washing One'), findsOneWidget);
      expect(find.text('Received Three'), findsOneWidget);
      expect(find.text('Ready Two'), findsNothing);
    });

    testWidgets('Overdue filter shows active orders past estimated ready', (
      tester,
    ) async {
      final past = Timestamp.fromDate(
        DateTime.now().subtract(const Duration(hours: 1)),
      );
      await db.collection('orders').doc('washing').update({
        'estimatedReadyAt': past,
      });
      await db.collection('orders').doc('ready').update({
        'estimatedReadyAt': past,
      });
      usePhoneSurface(tester);
      await pumpOrders(tester);

      await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Overdue'));
      await tester.tap(find.widgetWithText(ChoiceChip, 'Overdue'));
      await tester.pumpAndSettle();
      expect(find.text('Washing One'), findsOneWidget);
      expect(find.text('Ready Two'), findsNothing);
      expect(find.text('Received Three'), findsNothing);
    });
  });
}
