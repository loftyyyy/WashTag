import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../models/inventory.dart';
import '../models/order.dart';
import '../utils/formatters.dart';
import 'inventory_service.dart';

class DayRevenue {
  const DayRevenue(this.day, this.amount);

  final DateTime day;
  final int amount;
}

class SupplyUse {
  const SupplyUse({
    required this.name,
    required this.category,
    required this.amount,
  });

  final String name;
  final InventoryCategory category;
  final double amount;

  String get label => category == InventoryCategory.softener
      ? '${amount.round()} pack${amount.round() == 1 ? '' : 's'}'
      : formatMl(amount);
}

class DailySummaryData {
  const DailySummaryData({
    required this.day,
    required this.orders,
    required this.loads,
    required this.cashCollected,
    required this.cashDue,
    required this.last7Days,
    required this.supplies,
    required this.orderRows,
  });

  final DateTime day;
  final int orders;
  final int loads;
  final int cashCollected;
  final int cashDue;
  final List<DayRevenue> last7Days;
  final List<SupplyUse> supplies;
  final List<WashOrder> orderRows;
}

class DashboardData {
  const DashboardData({
    required this.orders,
    required this.cashCollected,
    required this.cashDue,
    required this.lowStock,
    required this.statusCounts,
  });

  final int orders;
  final int cashCollected;
  final int cashDue;
  final List<InventoryItem> lowStock;
  final Map<OrderStatus, int> statusCounts;
}

class ReportService {
  ReportService({FirebaseFirestore? firestore, InventoryService? inventory})
      : _db = firestore ?? FirebaseFirestore.instance,
        _inventory = inventory ?? InventoryService(firestore: firestore);

  final FirebaseFirestore _db;
  final InventoryService _inventory;

  static DateTime startOfDay(DateTime day) =>
      DateTime(day.year, day.month, day.day);

  Stream<List<WashOrder>> watchOrdersForDay(DateTime day) {
    final start = startOfDay(day);
    final end = start.add(const Duration(days: 1));
    return _db
        .collection('orders')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) =>
            snapshot.docs.map(WashOrder.fromDoc).toList(growable: false));
  }

  Future<List<WashOrder>> ordersForDay(DateTime day) async {
    final start = startOfDay(day);
    final end = start.add(const Duration(days: 1));
    final snapshot = await _db
        .collection('orders')
        .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('createdAt', isLessThan: Timestamp.fromDate(end))
        .orderBy('createdAt', descending: true)
        .get();
    return snapshot.docs.map(WashOrder.fromDoc).toList(growable: false);
  }

  Future<DailySummaryData> loadDailySummary(DateTime day) async {
    final start = startOfDay(day);
    final end = start.add(const Duration(days: 1));
    final weekStart = start.subtract(const Duration(days: 6));

    final results = await Future.wait([
      _db
          .collection('orders')
          .where('createdAt',
              isGreaterThanOrEqualTo: Timestamp.fromDate(weekStart))
          .where('createdAt', isLessThan: Timestamp.fromDate(end))
          .orderBy('createdAt')
          .get(),
      _inventory.getItems(),
    ]);

    final weekSnapshot =
        results[0] as QuerySnapshot<Map<String, dynamic>>;
    final items = results[1] as List<InventoryItem>;
    final weekOrders =
        weekSnapshot.docs.map(WashOrder.fromDoc).toList(growable: false);
    final orders = weekOrders
        .where((order) {
          final createdAt = order.createdAt;
          return createdAt != null &&
              !createdAt.isBefore(start) &&
              createdAt.isBefore(end);
        })
        .toList()
      ..sort((a, b) => b.createdAt!.compareTo(a.createdAt!));

    final revenue = <String, int>{};
    for (final order in weekOrders) {
      if (order.paymentStatus != PaymentStatus.paid) continue;
      final createdAt = order.createdAt;
      if (createdAt == null) continue;
      revenue.update(
        dateKey(createdAt),
        (value) => value + order.total,
        ifAbsent: () => order.total,
      );
    }
    final last7Days = List.generate(7, (index) {
      final date = weekStart.add(Duration(days: index));
      return DayRevenue(date, revenue[dateKey(date)] ?? 0);
    });

    final supplies = (await Future.wait(items.map((item) async {
      final movements = await _db
          .collection('inventoryItems')
          .doc(item.id)
          .collection('stockMovements')
          .where('at', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('at', isLessThan: Timestamp.fromDate(end))
          .get();
      var used = 0.0;
      for (final doc in movements.docs) {
        final movement = StockMovement.fromDoc(doc);
        if (movement.reason == StockReason.order && movement.delta < 0) {
          used += -movement.delta;
        }
      }
      if (used <= 0) return null;
      return SupplyUse(name: item.name, category: item.category, amount: used);
    })))
        .whereType<SupplyUse>()
        .toList(growable: false);

    return DailySummaryData(
      day: day,
      orders: orders.length,
      loads: orders.fold(0, (acc, order) => acc + order.loads),
      cashCollected: orders
          .where((order) => order.paymentStatus == PaymentStatus.paid)
          .fold(0, (acc, order) => acc + order.total),
      cashDue: orders
          .where((order) => order.paymentStatus == PaymentStatus.unpaid)
          .fold(0, (acc, order) => acc + order.total),
      last7Days: last7Days,
      supplies: supplies,
      orderRows: orders,
    );
  }

  Future<DashboardData> loadDashboard() async {
    final results = await Future.wait([
      ordersForDay(DateTime.now()),
      _db
          .collection('orders')
          .orderBy('createdAt', descending: true)
          .limit(200)
          .get(),
      _inventory.getItems(),
    ]);
    final today = results[0] as List<WashOrder>;
    final all = results[1] as QuerySnapshot<Map<String, dynamic>>;
    final items = results[2] as List<InventoryItem>;
    final allOrders = all.docs.map(WashOrder.fromDoc).toList(growable: false);
    final statusCounts = <OrderStatus, int>{
      for (final status in OrderStatus.values) status: 0,
    };
    for (final order in allOrders) {
      statusCounts.update(order.status, (value) => value + 1);
    }
    return DashboardData(
      orders: today.length,
      cashCollected: today
          .where((order) => order.paymentStatus == PaymentStatus.paid)
          .fold(0, (acc, order) => acc + order.total),
      cashDue: today
          .where((order) => order.paymentStatus == PaymentStatus.unpaid)
          .fold(0, (acc, order) => acc + order.total),
      lowStock: items.where((item) => item.isLow).toList(growable: false),
      statusCounts: statusCounts,
    );
  }

  static String buildCsv(List<WashOrder> orders) {
    final buffer = StringBuffer()
      ..writeln(
        'Order number,Customer,Phone,Weight kg,Loads,Status,Payment,'
        'Estimated total,Total,Price final,Created at',
      );
    final date = DateFormat('yyyy-MM-dd HH:mm');
    for (final order in orders) {
      String escape(String value) => '"${value.replaceAll('"', '""')}"';
      buffer.writeln([
        order.orderNumber,
        escape(order.customerName),
        escape(order.customerPhone),
        order.weightKg,
        order.loads,
        order.status.label,
        order.paymentStatus.name,
        order.estimatedTotal,
        order.total,
        order.priceFinal ? 'yes' : 'no',
        order.createdAt == null ? '' : date.format(order.createdAt!),
      ].join(','));
    }
    return buffer.toString();
  }
}
