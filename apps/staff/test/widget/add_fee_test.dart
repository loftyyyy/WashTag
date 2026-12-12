import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/order_service.dart';
import 'package:washtag/core/services/settings_service.dart';
import 'package:washtag/features/orders/add_fee_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  group('BB-STF003 / FN-004 extra fee and final price', () {
    testWidgets('preset updates total and exposes finalize actions',
        (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await db.collection('orders').doc('order-1').set(
            orderData(
              token: List.filled(32, 'a').join(),
              estimatedTotal: 145,
              total: 145,
            ),
          );
      final router = GoRouter(
        initialLocation: '/staff/orders/order-1/fee',
        routes: [
          GoRoute(
            path: '/staff/orders/:id/fee',
            builder: (context, state) =>
                AddFeeScreen(orderId: state.pathParameters['id']!),
          ),
          GoRoute(
            path: '/staff/orders/:id',
            builder: (context, state) =>
                const Scaffold(body: Text('Details stub')),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth()),
            Provider<SettingsProvider>.value(value: mockSettings()),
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

      expect(find.text('Base price (estimated)'), findsOneWidget);
      expect(find.text('₱145'), findsWidgets);

      await tester.tap(find.byType(CheckboxListTile).first);
      await tester.pumpAndSettle();

      expect(find.text('New total'), findsOneWidget);
      expect(find.text('₱175'), findsOneWidget);
      expect(find.text('Save and finalize price'), findsOneWidget);
      expect(find.text('Save without finalizing'), findsOneWidget);
    });
  });
}
