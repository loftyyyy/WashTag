import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/models/inventory.dart';
import 'package:washtag/core/models/order.dart';
import 'package:washtag/core/services/report_service.dart';

import '../helpers/fixtures.dart';

const requirement = 'BB-ADM001 / FN-004';

void main() {
  late FakeFirebaseFirestore db;
  late ReportService service;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await db
        .collection('orders')
        .doc('paid')
        .set(
          orderData(
            token: List.filled(32, 'a').join(),
            orderNumber: 1001,
            status: 'ready',
            priceFinal: true,
            paid: true,
            estimatedTotal: 145,
            total: 175,
          ),
        );
    await db
        .collection('orders')
        .doc('unpaid')
        .set(
          orderData(
            token: List.filled(32, 'b').join(),
            orderNumber: 1002,
            customerName: 'Juan Cruz',
            status: 'washing',
            weightKg: 8,
            loads: 2,
            estimatedTotal: 270,
            total: 270,
          ),
        );
    await db
        .doc('inventoryItems/detergent')
        .set(
          const InventoryItem(
            id: 'detergent',
            name: 'Laundry detergent',
            category: InventoryCategory.detergent,
            quantity: 900,
            reorderLevel: 1000,
            usagePerLoad: 100,
          ).toMap(),
        );
    await db
        .collection('inventoryItems')
        .doc('detergent')
        .collection('stockMovements')
        .doc('today')
        .set({
          'delta': -100.0,
          'reason': 'order',
          'at': Timestamp.fromDate(DateTime.now()),
        });
    service = ReportService(firestore: db);
  });

  group('$requirement daily metrics', () {
    test('sums orders, loads, paid cash, unpaid cash and supplies', () async {
      final today = DateTime.now();
      final summary = await service.loadSummary(start: today, end: today);
      expect(summary.orders, 2);
      expect(summary.loads, 3);
      expect(summary.cashCollected, 175);
      expect(summary.cashDue, 270);
      expect(summary.revenue.single.amount, 175);
      expect(summary.bucket, RevenueBucket.day);
      expect(summary.supplies.single.name, 'Laundry detergent');
      expect(summary.supplies.single.amount, 100);
    });

    test('custom ranges include older orders and bucket long ranges', () async {
      await db
          .collection('orders')
          .doc('older')
          .set(
            orderData(
              token: List.filled(32, 'c').join(),
              orderNumber: 1003,
              customerName: 'Ana Reyes',
              status: 'claimed',
              priceFinal: true,
              paid: true,
              total: 200,
              estimatedTotal: 170,
              createdAt: DateTime.now().subtract(const Duration(days: 45)),
            ),
          );

      final summary = await service.loadSummary(
        start: DateTime.now().subtract(const Duration(days: 90)),
        end: DateTime.now(),
      );

      expect(summary.orders, 3);
      expect(summary.cashCollected, 375);
      expect(summary.bucket, RevenueBucket.month);
      expect(
        summary.revenue.fold<int>(0, (total, point) => total + point.amount),
        375,
      );
    });

    test('sums stock movements for deactivated items too', () async {
      await db.doc('inventoryItems/retired-bleach').set(
        const InventoryItem(
          id: 'retired-bleach',
          name: 'Retired bleach',
          category: InventoryCategory.bleach,
          quantity: 0,
          reorderLevel: 500,
          active: false,
        ).toMap(),
      );
      await db
          .collection('inventoryItems')
          .doc('retired-bleach')
          .collection('stockMovements')
          .doc('old-use')
          .set({
            'delta': -50.0,
            'reason': 'order',
            'at': Timestamp.fromDate(DateTime.now()),
          });

      final today = DateTime.now();
      final summary = await service.loadSummary(start: today, end: today);

      expect(summary.supplies.map((supply) => supply.name), [
        'Laundry detergent',
        'Retired bleach',
      ]);
      expect(summary.supplies.last.amount, 50);
    });

    test('dashboard counts stages and low-stock items', () async {
      final dashboard = await service.loadDashboard();
      expect(dashboard.orders, 2);
      expect(dashboard.cashCollected, 175);
      expect(dashboard.cashDue, 270);
      expect(dashboard.statusCounts[OrderStatus.ready], 1);
      expect(dashboard.statusCounts[OrderStatus.washing], 1);
      expect(dashboard.lowStock.single.id, 'detergent');
    });

    test('dashboard counts older unpaid orders past the recent 200', () async {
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
          token: List.filled(32, 'c').join(),
          orderNumber: 1500,
          status: 'drying',
          createdAt: now.subtract(const Duration(days: 10)),
        ),
      );
      await batch.commit();

      final dashboard = await service.loadDashboard();

      expect(dashboard.statusCounts[OrderStatus.drying], 1);
      expect(
        dashboard.statusCounts.values.fold<int>(
          0,
          (acc, value) => acc + value,
        ),
        203,
      );
    });
  });
}
