import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/models/inventory.dart';
import 'package:washtag/core/models/shop_settings.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/inventory_service.dart';
import 'package:washtag/core/services/settings_service.dart';
import 'package:washtag/core/widgets/app_widgets.dart';
import 'package:washtag/features/admin/inventory_audit_screen.dart';
import 'package:washtag/features/inventory/inventory_list_screen.dart';
import 'package:washtag/features/inventory/restock_screen.dart';

import '../helpers/fixtures.dart';

class _FlakyInventory extends InventoryService {
  _FlakyInventory(this.fail) : super(firestore: FakeFirebaseFirestore());

  bool fail;

  @override
  Stream<List<InventoryItem>> watchItems() => fail
      ? Stream.error(Exception('offline'))
      : Stream.value(const <InventoryItem>[]);
}

class _PendingInventory extends InventoryService {
  _PendingInventory() : super(firestore: FakeFirebaseFirestore());

  final controller = StreamController<List<InventoryItem>>();

  @override
  Stream<List<InventoryItem>> watchItems() => controller.stream;
}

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
                Scaffold(body: Text('Restock stub ${state.extra}')),
          ),
          GoRoute(
            path: '/staff/inventory/:id',
            builder: (context, state) => Scaffold(
              body: Text('Item stub ${state.pathParameters['id']}'),
            ),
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

      await tester.ensureVisible(find.text('Laundry detergent'));
      await tester.tap(find.text('Laundry detergent'));
      await tester.pumpAndSettle();
      expect(find.text('Restock stub detergent'), findsOneWidget);
    });

    testWidgets('low-stock details icon and normal rows open item details', (
      tester,
    ) async {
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
            builder: (context, state) => Scaffold(
              body: Text('Item stub ${state.pathParameters['id']}'),
            ),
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

      await tester.tap(find.byTooltip('View Laundry detergent details'));
      await tester.pumpAndSettle();
      expect(find.text('Item stub detergent'), findsOneWidget);

      router.go('/staff/inventory');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Downy'));
      await tester.pumpAndSettle();
      expect(find.text('Item stub downy'), findsOneWidget);
    });

    testWidgets('audit log shows item, delta and the staff member', (
      tester,
    ) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await seedInventory(db);
      final movements = db
          .collection('inventoryItems')
          .doc('detergent')
          .collection('stockMovements');
      final now = Timestamp.fromDate(DateTime.now());
      await movements.doc('restock').set({
        'delta': 250.0,
        'reason': 'restock',
        'note': 'Delivery',
        'by': 'Admin User',
        'byEmail': 'admin@washtag.app',
        'byRole': 'admin',
        'at': now,
      });
      await movements.doc('adjustment').set({
        'delta': -20.0,
        'reason': 'adjustment',
        'note': 'Physical count',
        'by': 'Staff User',
        'byEmail': 'staff@washtag.app',
        'byRole': 'staff',
        'at': now,
      });
      await movements.doc('order').set({
        'delta': -100.0,
        'reason': 'order',
        'note': 'Order #1001',
        'by': 'Admin User',
        'byEmail': 'admin@washtag.app',
        'byRole': 'admin',
        'at': now,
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
      expect(find.text('Laundry detergent'), findsWidgets);
      expect(find.text('+250 ml'), findsOneWidget);
      expect(find.text('Admin User'), findsWidgets);
      expect(find.text('admin@washtag.app · Admin'), findsWidgets);
      expect(find.text('Delivery'), findsOneWidget);
      expect(find.text('Physical count'), findsOneWidget);
      expect(find.text('Order #1001'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Restock'));
      await tester.pumpAndSettle();
      expect(find.text('Delivery'), findsOneWidget);
      expect(find.text('Physical count'), findsNothing);
      expect(find.text('Order #1001'), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Adjustment'));
      await tester.pumpAndSettle();
      expect(find.text('Delivery'), findsNothing);
      expect(find.text('Physical count'), findsOneWidget);
      expect(find.text('Order #1001'), findsNothing);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Order deduction'));
      await tester.pumpAndSettle();
      expect(find.text('Delivery'), findsNothing);
      expect(find.text('Physical count'), findsNothing);
      expect(find.text('Order #1001'), findsOneWidget);

      await tester.tap(find.widgetWithText(ChoiceChip, 'All'));
      await tester.pumpAndSettle();
      expect(find.text('Delivery'), findsOneWidget);
      expect(find.text('Physical count'), findsOneWidget);
      expect(find.text('Order #1001'), findsOneWidget);
    });

    testWidgets('restock item list shows error and retries', (tester) async {
      usePhoneSurface(tester);
      final inventory = _FlakyInventory(true);
      final router = GoRouter(
        initialLocation: '/staff/inventory/restock',
        routes: [
          GoRoute(
            path: '/staff/inventory/restock',
            builder: (context, state) => const RestockScreen(),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            ChangeNotifierProvider<SettingsProvider>.value(
              value: mockSettings(),
            ),
            Provider<InventoryService>.value(value: inventory),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not load inventory items.'), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Choose an item'), findsNothing);

      inventory.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Choose an item'), findsOneWidget);
    });

    testWidgets('new bleach item defaults usage to the bleach setting', (
      tester,
    ) async {
      usePhoneSurface(tester);
      final router = GoRouter(
        initialLocation: '/staff/inventory/restock',
        routes: [
          GoRoute(
            path: '/staff/inventory/restock',
            builder: (context, state) => const RestockScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            ChangeNotifierProvider<SettingsProvider>.value(
              value: mockSettings(
                ShopSettings.defaults.copyWith(
                  detergentMlPerLoad: 120,
                  bleachMlPerLoad: 50,
                ),
              ),
            ),
            Provider<InventoryService>.value(
              value: InventoryService(firestore: FakeFirebaseFirestore()),
            ),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ChoiceChip, 'New item'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Bleach'));
      await tester.pumpAndSettle();

      final usageField = find.descendant(
        of: find.widgetWithText(LabeledField, 'Usage per load'),
        matching: find.byType(TextFormField),
      );
      expect(tester.widget<TextFormField>(usageField).controller!.text, '50');
    });

    testWidgets('restock list shows loading until inventory arrives', (
      tester,
    ) async {
      usePhoneSurface(tester);
      final inventory = _PendingInventory();
      addTearDown(inventory.controller.close);
      final router = GoRouter(
        initialLocation: '/staff/inventory/restock',
        routes: [
          GoRoute(
            path: '/staff/inventory/restock',
            builder: (context, state) => const RestockScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            ChangeNotifierProvider<SettingsProvider>.value(
              value: mockSettings(),
            ),
            Provider<InventoryService>.value(value: inventory),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(LoadingView), findsOneWidget);
      expect(find.text('Choose an item'), findsNothing);

      inventory.controller.add(const [
        InventoryItem(
          id: 'downy',
          name: 'Downy',
          category: InventoryCategory.softener,
          quantity: 40,
          reorderLevel: 10,
          unitPrice: 10,
        ),
      ]);
      await tester.pumpAndSettle();

      expect(find.byType(LoadingView), findsNothing);
      expect(find.text('Choose an item'), findsOneWidget);
    });

    testWidgets('restock route extra preselects the item', (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await seedInventory(db);
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: TextButton(
                onPressed: () =>
                    context.push('/staff/inventory/restock', extra: 'downy'),
                child: const Text('Open restock'),
              ),
            ),
          ),
          GoRoute(
            path: '/staff/inventory/restock',
            builder: (context, state) => const RestockScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            ChangeNotifierProvider<SettingsProvider>.value(
              value: mockSettings(),
            ),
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

      await tester.tap(find.text('Open restock'));
      await tester.pumpAndSettle();

      expect(find.text('Downy (40 packs)'), findsOneWidget);
      expect(find.text('Current stock'), findsOneWidget);
      expect(find.text('New stock'), findsOneWidget);
    });
  });
}
