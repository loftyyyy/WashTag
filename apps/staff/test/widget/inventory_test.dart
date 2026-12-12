import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/inventory_service.dart';
import 'package:washtag/features/admin/inventory_audit_screen.dart';
import 'package:washtag/features/inventory/inventory_list_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  group('BB-STF004 / FN-003 inventory low stock and history entry points', () {
    testWidgets('shows low-stock badge and grouped items', (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await seedInventory(db);
      await db.doc('inventoryItems/detergent').update({'quantity': 900.0});
      final router = GoRouter(
        initialLocation: '/staff/inventory',
        routes: [
          GoRoute(
            path: '/staff/inventory',
            builder: (context, state) => const InventoryListScreen(),
          ),
          GoRoute(
            path: '/staff/inventory/restock',
            builder: (context, state) =>
                const Scaffold(body: Text('Restock stub')),
          ),
          GoRoute(
            path: '/staff/inventory/:id',
            builder: (context, state) =>
                const Scaffold(body: Text('Item stub')),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth()),
            Provider<InventoryService>.value(
              value: InventoryService(firestore: db),
            ),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Laundry detergent'), findsOneWidget);
      expect(find.text('Low stock'), findsOneWidget);
      expect(find.text('Downy'), findsOneWidget);
      expect(find.text('Restock'), findsOneWidget);
    });

    testWidgets('audit log shows item, delta and the staff member', (
      tester,
    ) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await seedInventory(db);
      await db
          .collection('inventoryItems')
          .doc('detergent')
          .collection('stockMovements')
          .doc('restock')
          .set({
            'delta': 250.0,
            'reason': 'restock',
            'note': 'Delivery',
            'by': 'Admin User',
            'byEmail': 'admin@washtag.app',
            'byRole': 'admin',
            'at': Timestamp.fromDate(DateTime.now()),
          });
      final router = GoRouter(
        initialLocation: '/admin/inventory-audit',
        routes: [
          GoRoute(
            path: '/admin/inventory-audit',
            builder: (context, state) => const InventoryAuditScreen(),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            Provider<InventoryService>.value(
              value: InventoryService(firestore: db),
            ),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Inventory change log'), findsOneWidget);
      expect(find.text('Laundry detergent'), findsOneWidget);
      expect(find.text('+250 ml'), findsOneWidget);
      expect(find.text('Admin User'), findsOneWidget);
      expect(find.text('admin@washtag.app · Admin'), findsOneWidget);
      expect(find.text('Delivery'), findsOneWidget);
    });
  });
}
