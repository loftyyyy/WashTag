import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/models/inventory.dart';
import 'package:washtag/core/services/inventory_service.dart';

import '../helpers/fixtures.dart';

const requirement = 'WB-STF002 / BB-STF004';

void main() {
  late FakeFirebaseFirestore db;
  late InventoryService service;

  setUp(() async {
    db = FakeFirebaseFirestore();
    service = InventoryService(firestore: db);
    await db
        .doc('inventoryItems/detergent')
        .set(
          const InventoryItem(
            id: 'detergent',
            name: 'Laundry detergent',
            category: InventoryCategory.detergent,
            quantity: 500,
            reorderLevel: 1000,
            usagePerLoad: 100,
          ).toMap(),
        );
  });

  group('$requirement Inventory quantities and movements', () {
    test('restock adds quantity and writes a restock movement', () async {
      await service.restock(
        itemId: 'detergent',
        quantity: 250,
        note: 'Delivery',
        actor: testUser(),
      );

      final item = await db.doc('inventoryItems/detergent').get();
      expect(item.data()!['quantity'], 750);
      final movements = await db
          .collection('inventoryItems')
          .doc('detergent')
          .collection('stockMovements')
          .get();
      expect(movements.docs.single.data()['reason'], 'restock');
      expect(movements.docs.single.data()['delta'], 250);
    });

    test('audit log keeps actor, item, delta and timestamp context', () async {
      await service.restock(
        itemId: 'detergent',
        quantity: 250,
        note: 'Delivery',
        actor: testUser(admin: true),
      );

      final entries = await service.loadAuditLog();
      expect(entries.single.item.name, 'Laundry detergent');
      expect(entries.single.movement.delta, 250);
      expect(entries.single.movement.reason, StockReason.restock);
      expect(entries.single.movement.by, 'Admin User');
      expect(entries.single.movement.byEmail, 'admin@washtag.app');
      expect(entries.single.movement.byRole, 'admin');
      expect(entries.single.movement.at, isNotNull);
    });

    test(
      'adjust count writes an adjustment movement with exact delta',
      () async {
        await service.adjust(
          itemId: 'detergent',
          newQuantity: 420,
          note: 'Physical count',
          actor: testUser(),
        );

        final item = await db.doc('inventoryItems/detergent').get();
        expect(item.data()!['quantity'], 420);
        final movement =
            (await db
                    .collection('inventoryItems')
                    .doc('detergent')
                    .collection('stockMovements')
                    .get())
                .docs
                .single
                .data();
        expect(movement['reason'], 'adjustment');
        expect(movement['delta'], -80);
      },
    );

    test('adjust count rejects negative quantities', () async {
      await expectLater(
        service.adjust(
          itemId: 'detergent',
          newQuantity: -1,
          note: '',
          actor: testUser(),
        ),
        throwsA(isA<InventoryException>()),
      );
    });

    test('low stock is quantity at or below reorder level', () {
      final item = InventoryItem.fromMap('x', {
        'name': 'Bleach',
        'category': 'bleach',
        'quantity': 500,
        'reorderLevel': 500,
      });
      expect(item.isLow, isTrue);
    });

    test('getItems can include deactivated items', () async {
      await db.doc('inventoryItems/retired').set(
        const InventoryItem(
          id: 'retired',
          name: 'Retired softener',
          category: InventoryCategory.softener,
          quantity: 0,
          reorderLevel: 10,
          active: false,
        ).toMap(),
      );

      expect((await service.getItems()).map((item) => item.id), [
        'detergent',
      ]);
      expect(
        (await service.getItems(includeInactive: true)).map((item) => item.id),
        containsAll(['detergent', 'retired']),
      );
    });
  });
}
