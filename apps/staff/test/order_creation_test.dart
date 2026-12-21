import 'dart:math';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/models/app_user.dart';
import 'package:washtag/core/models/inventory.dart';
import 'package:washtag/core/models/order.dart';
import 'package:washtag/core/models/shop_settings.dart';
import 'package:washtag/core/services/order_service.dart';
import 'package:washtag/core/services/token_service.dart';

const actor = AppUser(
  name: 'Shop Admin',
  email: 'admin@washtag.app',
  role: UserRole.admin,
  active: true,
);

Future<FakeFirebaseFirestore> seed() async {
  final db = FakeFirebaseFirestore();
  await db.doc('settings/shop').set(ShopSettings.defaults.toMap());
  await db
      .doc('inventoryItems/detergent')
      .set(
        const InventoryItem(
          id: 'detergent',
          name: 'Laundry detergent',
          category: InventoryCategory.detergent,
          quantity: 5000,
          reorderLevel: 1000,
          usagePerLoad: 100,
        ).toMap(),
      );
  await db
      .doc('inventoryItems/bleach')
      .set(
        const InventoryItem(
          id: 'bleach',
          name: 'Bleach',
          category: InventoryCategory.bleach,
          quantity: 2000,
          reorderLevel: 500,
          usagePerLoad: 50,
        ).toMap(),
      );
  await db
      .doc('inventoryItems/downy')
      .set(
        const InventoryItem(
          id: 'downy',
          name: 'Downy',
          category: InventoryCategory.softener,
          quantity: 40,
          reorderLevel: 10,
          unitPrice: 10,
        ).toMap(),
      );
  return db;
}

Future<CreatedOrder> createSampleOrder(
  OrderService service, {
  double weightKg = 4.5,
  List<SoftenerLine> softener = const [
    SoftenerLine(itemId: 'downy', brandName: 'Downy', qty: 1, unitPrice: 10),
  ],
  DateTime? estimatedReadyAt,
}) => service.createOrder(
  customerName: 'Maria Santos',
  customerPhone: '09171234521',
  weightKg: weightKg,
  bleach: false,
  foldPack: false,
  softener: softener,
  estimatedReadyAt:
      estimatedReadyAt ?? DateTime.now().add(const Duration(hours: 24)),
  settings: ShopSettings.defaults,
  actor: actor,
);

void main() {
  late FakeFirebaseFirestore db;
  late OrderService service;

  setUp(() async {
    db = await seed();
    service = OrderService(
      firestore: db,
      tokenService: TrackingTokenService(random: Random(3)),
    );
  });

  test(
    'creates order, tracking, number, and inventory movements atomically',
    () async {
      final created = await createSampleOrder(service);

      expect(created.orderNumber, 1001);
      expect(created.total, 145);
      expect(created.trackingToken, matches(RegExp(r'^[0-9a-f]{32}$')));

      final orderDoc = await db.collection('orders').doc(created.orderId).get();
      final order = WashOrder.fromDoc(orderDoc);
      expect(order.loads, 1);
      expect(order.washPrice, 135);
      expect(order.estimatedTotal, 145);
      expect(order.priceFinal, isFalse);
      expect(order.status, OrderStatus.received);
      expect(order.paymentStatus, PaymentStatus.unpaid);
      expect(order.softener.single.brandName, 'Downy');

      final tracking = await db
          .collection('tracking')
          .doc(created.trackingToken)
          .get();
      expect(tracking.exists, isTrue);
      expect(tracking.data()!['orderNumber'], 1001);
      expect(tracking.data()!['firstName'], 'Maria');
      expect(tracking.data()!['maskedPhone'], '09XX-XXX-**21');
      expect(tracking.data()!['summary'], 'Wash, dry, Downy x1');
      expect(tracking.data()!['estimatedTotal'], 145);
      expect(tracking.data()!['total'], 145);
      expect(tracking.data()!['priceFinal'], isFalse);
      expect(tracking.data()!['paymentNote'], 'cash_at_pickup');
      expect(tracking.data()!['expiresAt'], isNull);

      final detergent = await db.doc('inventoryItems/detergent').get();
      expect(detergent.data()!['quantity'], 4900);
      final downy = await db.doc('inventoryItems/downy').get();
      expect(downy.data()!['quantity'], 39);

      final movements = await db
          .collection('inventoryItems')
          .doc('detergent')
          .collection('stockMovements')
          .get();
      expect(movements.docs.length, 1);
      expect(movements.docs.single.data()['delta'], -100);
      expect(movements.docs.single.data()['reason'], 'order');
      expect(movements.docs.single.data()['orderId'], created.orderId);
      expect(movements.docs.single.data()['by'], 'Shop Admin');
      expect(movements.docs.single.data()['byEmail'], 'admin@washtag.app');

      final softenerMovements = await db
          .collection('inventoryItems')
          .doc('downy')
          .collection('stockMovements')
          .get();
      expect(softenerMovements.docs.single.data()['delta'], -1);

      final counter = await db.doc('counters/orders').get();
      expect(counter.data()!['next'], 1002);
    },
  );

  test('clamps stock at zero and still creates the order', () async {
    await db.doc('inventoryItems/downy').update({'quantity': 0});
    final created = await createSampleOrder(service);
    final downy = await db.doc('inventoryItems/downy').get();
    expect(downy.data()!['quantity'], 0);
    final movements = await db
        .collection('inventoryItems')
        .doc('downy')
        .collection('stockMovements')
        .get();
    expect(movements.docs.single.data()['delta'], 0);
    final order = await db.collection('orders').doc(created.orderId).get();
    expect(order.exists, isTrue);
  });

  test('second order uses the next number and a different token', () async {
    final first = await createSampleOrder(service);
    final second = await createSampleOrder(service);
    expect(second.orderNumber, 1002);
    expect(second.trackingToken, isNot(first.trackingToken));
  });

  test('fees finalize the total and lock it', () async {
    final created = await createSampleOrder(service);
    await service.saveFees(
      orderId: created.orderId,
      fees: const [ExtraFee(label: 'Thick items drying fee', amount: 30)],
      finalize: true,
    );

    final order = await service.getOrder(created.orderId);
    expect(order.total, 175);
    expect(order.priceFinal, isTrue);
    final tracking = await db
        .collection('tracking')
        .doc(order.trackingToken)
        .get();
    expect(tracking.data()!['total'], 175);
    expect(tracking.data()!['priceFinal'], isTrue);

    await expectLater(
      service.saveFees(
        orderId: created.orderId,
        fees: const [ExtraFee(label: 'Late fee', amount: 10)],
        finalize: true,
      ),
      throwsA(isA<OrderException>()),
    );
  });

  test('cannot mark paid before the price is final', () async {
    final created = await createSampleOrder(service);
    await expectLater(
      service.markPaid(created.orderId),
      throwsA(isA<OrderException>()),
    );
  });

  test('cannot claim until final and paid, then sets expiry', () async {
    final created = await createSampleOrder(service);
    await service.updateStatus(
      orderId: created.orderId,
      newStatus: OrderStatus.ready,
      actor: actor,
    );
    await expectLater(
      service.updateStatus(
        orderId: created.orderId,
        newStatus: OrderStatus.claimed,
        actor: actor,
      ),
      throwsA(isA<OrderException>()),
    );

    await service.finalizePrice(created.orderId);
    await service.markPaid(created.orderId);
    final claimed = await service.updateStatus(
      orderId: created.orderId,
      newStatus: OrderStatus.claimed,
      actor: actor,
    );

    expect(claimed.status, OrderStatus.claimed);
    expect(claimed.claimedAt, isNotNull);
    final tracking = await db
        .collection('tracking')
        .doc(claimed.trackingToken)
        .get();
    expect(tracking.data()!['expiresAt'], isNotNull);
    expect(tracking.data()!['status'], 'claimed');

    final history = await db
        .collection('orders')
        .doc(created.orderId)
        .collection('statusHistory')
        .get();
    expect(history.docs.length, 3);
  });

  test('admin reopening a claimed order clears claimedAt and expiry', () async {
    final created = await createSampleOrder(service);
    await service.updateStatus(
      orderId: created.orderId,
      newStatus: OrderStatus.ready,
      actor: actor,
    );
    await service.finalizePrice(created.orderId);
    await service.markPaid(created.orderId);
    final claimed = await service.updateStatus(
      orderId: created.orderId,
      newStatus: OrderStatus.claimed,
      actor: actor,
    );

    final reopened = await service.updateStatus(
      orderId: created.orderId,
      newStatus: OrderStatus.ready,
      actor: actor,
    );
    expect(reopened.status, OrderStatus.ready);
    expect(reopened.claimedAt, isNull);
    final tracking = await db
        .collection('tracking')
        .doc(claimed.trackingToken)
        .get();
    expect(tracking.data()!['expiresAt'], isNull);
    expect(tracking.data()!['status'], 'ready');
  });

  test('staff cannot move an order backward but admin can', () async {
    final created = await createSampleOrder(service);
    await service.updateStatus(
      orderId: created.orderId,
      newStatus: OrderStatus.washing,
      actor: actor,
    );
    const staff = AppUser(
      name: 'Staff',
      email: 'staff@washtag.app',
      role: UserRole.staff,
      active: true,
    );
    await expectLater(
      service.updateStatus(
        orderId: created.orderId,
        newStatus: OrderStatus.received,
        actor: staff,
      ),
      throwsA(isA<OrderException>()),
    );
    await service.updateStatus(
      orderId: created.orderId,
      newStatus: OrderStatus.received,
      actor: actor,
    );
    final order = await service.getOrder(created.orderId);
    expect(order.status, OrderStatus.received);
  });

  test('rejects weight above 100 kg', () async {
    await expectLater(
      createSampleOrder(service, weightKg: 100.1),
      throwsA(isA<OrderException>()),
    );
  });

  test('rejects a past pickup estimate', () async {
    await expectLater(
      createSampleOrder(
        service,
        estimatedReadyAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      throwsA(isA<OrderException>()),
    );
  });

  test('rejects updating pickup to a past time', () async {
    final created = await createSampleOrder(service);
    await expectLater(
      service.updateEstimatedReadyAt(
        orderId: created.orderId,
        estimatedReadyAt: DateTime.now().subtract(const Duration(hours: 1)),
      ),
      throwsA(isA<OrderException>()),
    );
  });

  test('pickup estimate updates flow to the tracking doc', () async {
    final created = await createSampleOrder(service);
    final readyAt = DateTime.now().add(const Duration(days: 2));
    await service.updateEstimatedReadyAt(
      orderId: created.orderId,
      estimatedReadyAt: readyAt,
    );
    final order = await service.getOrder(created.orderId);
    expect(order.estimatedReadyAt, readyAt);
    final tracking = await db
        .collection('tracking')
        .doc(order.trackingToken)
        .get();
    expect((tracking.data()!['estimatedReadyAt'] as dynamic).toDate(), readyAt);
  });
}
