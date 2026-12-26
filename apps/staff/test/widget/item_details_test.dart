import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/models/inventory.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/inventory_service.dart';
import 'package:washtag/core/widgets/app_widgets.dart';
import 'package:washtag/features/inventory/item_details_screen.dart';

import '../helpers/fixtures.dart';

class _ItemErrorInventory extends InventoryService {
  _ItemErrorInventory() : super(firestore: FakeFirebaseFirestore());

  @override
  Stream<InventoryItem?> watchItem(String itemId) =>
      Stream.error(Exception('offline'));
}

class _PendingItemInventory extends InventoryService {
  _PendingItemInventory() : super(firestore: FakeFirebaseFirestore());

  final controller = StreamController<InventoryItem?>();

  @override
  Stream<InventoryItem?> watchItem(String itemId) => controller.stream;

  @override
  Stream<List<StockMovement>> watchMovements(
    String itemId, {
    int limit = 50,
  }) => Stream<List<StockMovement>>.empty();
}

Future<void> _pumpItemDetails(
  WidgetTester tester,
  InventoryService inventory, {
  String itemId = 'detergent',
  bool settle = true,
}) async {
  usePhoneSurface(tester);
  final router = GoRouter(
    initialLocation: '/staff/inventory/$itemId',
    routes: [
      GoRoute(
        path: '/staff/inventory/:id',
        builder: (context, state) =>
            ItemDetailsScreen(itemId: state.pathParameters['id']!),
      ),
    ],
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthProvider>.value(value: mockAuth()),
        Provider<InventoryService>.value(value: inventory),
      ],
      child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    ),
  );
  await tester.pump();
  if (settle) await tester.pumpAndSettle();
}

void main() {
  testWidgets('item details shows a load error instead of not found', (
    tester,
  ) async {
    await _pumpItemDetails(tester, _ItemErrorInventory());

    expect(
      find.text('Could not load this item. Check your connection and try again.'),
      findsOneWidget,
    );
    expect(find.text('Item not found.'), findsNothing);
  });

  testWidgets('missing item still shows item not found', (tester) async {
    await _pumpItemDetails(
      tester,
      InventoryService(firestore: FakeFirebaseFirestore()),
    );

    expect(find.text('Item not found.'), findsOneWidget);
  });

  testWidgets('item details shows loading until the item arrives', (
    tester,
  ) async {
    final inventory = _PendingItemInventory();
    addTearDown(inventory.controller.close);
    await _pumpItemDetails(tester, inventory, settle: false);

    expect(find.text('Item details'), findsOneWidget);
    expect(find.byType(LoadingView), findsOneWidget);

    inventory.controller.add(
      const InventoryItem(
        id: 'detergent',
        name: 'Laundry detergent',
        category: InventoryCategory.detergent,
        quantity: 5000,
        reorderLevel: 1000,
        usagePerLoad: 100,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoadingView), findsNothing);
    expect(find.text('Laundry detergent'), findsOneWidget);
    expect(find.text('5 L'), findsOneWidget);
    expect(find.text('No movements yet.'), findsOneWidget);
  });

  testWidgets('item details shows detergent stock and usage rules', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    await seedInventory(db);
    await _pumpItemDetails(tester, InventoryService(firestore: db));

    expect(find.text('Laundry detergent'), findsOneWidget);
    expect(find.text('In stock'), findsOneWidget);
    expect(find.text('5 L'), findsOneWidget);
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('Detergent'), findsOneWidget);
    expect(find.text('Reorder level'), findsOneWidget);
    expect(find.text('1 L'), findsOneWidget);
    expect(find.text('Usage'), findsOneWidget);
    expect(find.text('100 ml per load'), findsOneWidget);
    expect(find.text('Restock'), findsOneWidget);
    expect(find.text('Adjust count'), findsOneWidget);
    expect(find.text('Stock history'), findsOneWidget);
    expect(find.text('No movements yet.'), findsOneWidget);
  });

  testWidgets('item details shows softener price per pack', (tester) async {
    final db = FakeFirebaseFirestore();
    await seedInventory(db);
    await _pumpItemDetails(
      tester,
      InventoryService(firestore: db),
      itemId: 'downy',
    );

    expect(find.text('Downy'), findsOneWidget);
    expect(find.text('40 packs'), findsOneWidget);
    expect(find.text('Fabric softener'), findsOneWidget);
    expect(find.text('Price per pack'), findsOneWidget);
    expect(find.text('₱10'), findsOneWidget);
    expect(find.text('Usage'), findsNothing);
  });

  testWidgets('adjust dialog validates and saves a new count', (tester) async {
    final db = FakeFirebaseFirestore();
    await seedInventory(db);
    await _pumpItemDetails(tester, InventoryService(firestore: db));

    await tester.tap(find.text('Adjust count'));
    await tester.pumpAndSettle();
    expect(find.text('Adjust Laundry detergent'), findsOneWidget);

    final quantityField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == 'New count (ml)',
    );
    final noteField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.labelText == 'Note (optional)',
    );

    await tester.enterText(quantityField, '');
    await tester.tap(find.widgetWithText(FilledButton, 'Save count'));
    await tester.pump();
    expect(find.text('Enter a valid count.'), findsOneWidget);
    expect(find.text('Adjust Laundry detergent'), findsOneWidget);

    await tester.enterText(quantityField, '4500');
    await tester.enterText(noteField, 'Physical count');
    await tester.tap(find.widgetWithText(FilledButton, 'Save count'));
    await tester.pumpAndSettle();

    expect(find.text('Adjust Laundry detergent'), findsNothing);
    expect(find.text('Count adjusted.'), findsOneWidget);
    expect(
      (await db.doc('inventoryItems/detergent').get()).data()!['quantity'],
      4500.0,
    );
  });
}
