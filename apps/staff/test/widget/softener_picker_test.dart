import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/models/inventory.dart';
import 'package:washtag/core/models/order.dart';
import 'package:washtag/core/services/inventory_service.dart';
import 'package:washtag/core/widgets/app_widgets.dart';
import 'package:washtag/features/orders/softener_picker_screen.dart';

import '../helpers/fixtures.dart';

class _PendingInventory extends InventoryService {
  _PendingInventory() : super(firestore: FakeFirebaseFirestore());

  final controller = StreamController<List<InventoryItem>>();

  @override
  Stream<List<InventoryItem>> watchItems() => controller.stream;
}

Future<void> _openPicker(
  WidgetTester tester,
  InventoryService inventory, {
  List<SoftenerLine>? initial,
  required void Function(List<SoftenerLine>? result) onResult,
  bool settle = true,
}) async {
  usePhoneSurface(tester);
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(
          body: TextButton(
            onPressed: () async {
              final result = await context.push<List<SoftenerLine>>(
                '/staff/orders/softener',
                extra: initial,
              );
              onResult(result);
            },
            child: const Text('Open picker'),
          ),
        ),
      ),
      GoRoute(
        path: '/staff/orders/softener',
        builder: (context, state) => const SoftenerPickerScreen(),
      ),
    ],
  );
  await tester.pumpWidget(
    Provider<InventoryService>.value(
      value: inventory,
      child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Open picker'));
  await tester.pump();
  if (settle) await tester.pumpAndSettle();
}

void main() {
  testWidgets('softener picker shows loading until brands arrive', (
    tester,
  ) async {
    final inventory = _PendingInventory();
    addTearDown(inventory.controller.close);
    List<SoftenerLine>? picked;

    await _openPicker(
      tester,
      inventory,
      onResult: (result) => picked = result,
      settle: false,
    );

    expect(find.byType(LoadingView), findsOneWidget);
    expect(find.text('No softener brands yet'), findsNothing);

    inventory.controller.add(
      const [
        InventoryItem(
          id: 'downy',
          name: 'Downy',
          category: InventoryCategory.softener,
          quantity: 40,
          reorderLevel: 10,
          unitPrice: 10,
        ),
      ],
    );
    await tester.pumpAndSettle();

    expect(find.byType(LoadingView), findsNothing);
    expect(find.text('Downy'), findsOneWidget);
    expect(find.text('No softener brands yet'), findsNothing);
    expect(picked, isNull);
  });

  testWidgets('softener picker lists only softeners and adds a selection', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    await seedInventory(db);
    await db.doc('inventoryItems/downy').update({'quantity': 5.0});
    List<SoftenerLine>? picked;

    await _openPicker(
      tester,
      InventoryService(firestore: db),
      onResult: (result) => picked = result,
    );

    expect(find.text('Laundry detergent'), findsNothing);
    expect(find.text('Downy'), findsOneWidget);
    expect(find.text('Low stock'), findsOneWidget);
    expect(find.text('₱10 per pack · 5 packs left'), findsOneWidget);

    await tester.tap(find.byTooltip('Increase quantity').first);
    await tester.pump();
    expect(find.text('Downy x1'), findsOneWidget);
    expect(find.text('₱10'), findsOneWidget);

    await tester.tap(find.text('Add to order'));
    await tester.pumpAndSettle();

    expect(picked, isNotNull);
    expect(picked, hasLength(1));
    expect(picked!.single.itemId, 'downy');
    expect(picked!.single.brandName, 'Downy');
    expect(picked!.single.qty, 1);
    expect(picked!.single.unitPrice, 10);
  });

  testWidgets('softener picker requires at least one pack', (tester) async {
    List<SoftenerLine>? picked;
    await _openPicker(
      tester,
      InventoryService(firestore: FakeFirebaseFirestore()),
      onResult: (result) => picked = result,
    );

    expect(find.text('No softener brands yet'), findsOneWidget);
    await tester.tap(find.text('Add to order'));
    await tester.pump();

    expect(find.text('Choose at least one pack.'), findsOneWidget);
    expect(picked, isNull);
  });

  testWidgets('softener picker prefills existing selections and other brand', (
    tester,
  ) async {
    final db = FakeFirebaseFirestore();
    await seedInventory(db);
    List<SoftenerLine>? picked;
    await _openPicker(
      tester,
      InventoryService(firestore: db),
      initial: const [
        SoftenerLine(itemId: 'downy', brandName: 'Downy', qty: 2, unitPrice: 10),
        SoftenerLine(brandName: 'Champion', qty: 3, unitPrice: 15),
      ],
      onResult: (result) => picked = result,
    );

    expect(find.text('Downy x2, Champion x3'), findsOneWidget);
    expect(find.text('₱65'), findsOneWidget);

    final nameField = find.byWidgetPredicate(
      (widget) =>
          widget is TextFormField &&
          widget.decoration?.labelText == 'Brand name',
    );
    final priceField = find.byWidgetPredicate(
      (widget) =>
          widget is TextFormField &&
          widget.decoration?.labelText == 'Price per pack',
    );
    expect(tester.widget<TextFormField>(nameField).controller!.text, 'Champion');
    expect(tester.widget<TextFormField>(priceField).controller!.text, '15');

    await tester.tap(find.text('Add to order'));
    await tester.pumpAndSettle();

    expect(picked, isNotNull);
    expect(picked, hasLength(2));
    expect(picked![0].itemId, 'downy');
    expect(picked![0].qty, 2);
    expect(picked![1].itemId, isNull);
    expect(picked![1].brandName, 'Champion');
    expect(picked![1].qty, 3);
    expect(picked![1].unitPrice, 15);
  });

  testWidgets('other brand with quantity requires a name', (tester) async {
    List<SoftenerLine>? picked;
    await _openPicker(
      tester,
      InventoryService(firestore: FakeFirebaseFirestore()),
      initial: const [SoftenerLine(brandName: '', qty: 1, unitPrice: 15)],
      onResult: (result) => picked = result,
    );

    await tester.tap(find.text('Add to order'));
    await tester.pump();

    expect(find.text('Enter the other brand name.'), findsOneWidget);
    expect(picked, isNull);
  });
}
