import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../models/inventory.dart';
import '../models/order.dart';
import '../utils/formatters.dart';
import 'inventory_service.dart';

enum RevenueBucket { day, week, month }

class RevenuePoint {
  const RevenuePoint(this.start, this.amount);

  final DateTime start;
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

class SummaryData {
  const SummaryData({
    required this.start,
    required this.end,
    required this.trendStart,
    required this.orders,
    required this.loads,
    required this.cashCollected,
    required this.cashDue,
    required this.bucket,
    required this.revenue,
    required this.supplies,
    required this.orderRows,
  });

  /// First and last calendar day included in the summary totals.
  final DateTime start;
  final DateTime end;

  /// First day plotted in the revenue trend (may precede [start]).
  final DateTime trendStart;
  final int orders;
  final int loads;
  final int cashCollected;
  final int cashDue;
  final RevenueBucket bucket;
  final List<RevenuePoint> revenue;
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

  static DateTime startOfWeek(DateTime day) {
    final start = startOfDay(day);
    return start.subtract(Duration(days: start.weekday - 1));
  }

  static DateTime startOfMonth(DateTime day) => DateTime(day.year, day.month);

  Stream<List<WashOrder>> watchOrdersForDay(DateTime day) {
    final start = startOfDay(day);
    final end = start.add(const Duration(days: 1));
    return _watchOrders(start, end);
  }

  Future<List<WashOrder>> ordersForDay(DateTime day) =>
      ordersBetween(start: day, end: day);

  Future<List<WashOrder>> ordersBetween({
    required DateTime start,
    required DateTime end,
  }) async {
    final first = startOfDay(start);
    final endExclusive = startOfDay(end).add(const Duration(days: 1));
    final snapshot = await _ordersQuery(first, endExclusive).get();
    return snapshot.docs.map(WashOrder.fromDoc).toList(growable: false);
  }

  Stream<List<WashOrder>> _watchOrders(DateTime start, DateTime end) =>
      _ordersQuery(start, end).snapshots().map(
        (snapshot) =>
            snapshot.docs.map(WashOrder.fromDoc).toList(growable: false),
      );

  Query<Map<String, dynamic>> _ordersQuery(DateTime start, DateTime end) => _db
      .collection('orders')
      .where('createdAt', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
      .where('createdAt', isLessThan: Timestamp.fromDate(end))
      .orderBy('createdAt', descending: true);

  /// Totals cover [start]..[end]. The revenue chart starts at [trendStart]
  /// so a daily view can still show the last seven days.
  Future<SummaryData> loadSummary({
    required DateTime start,
    required DateTime end,
    DateTime? trendStart,
  }) async {
    final first = startOfDay(start);
    final last = startOfDay(end);
    final endExclusive = last.add(const Duration(days: 1));
    final chartStart = startOfDay(trendStart ?? first);

    final results = await Future.wait([
      _ordersQuery(chartStart, endExclusive).get(),
      _inventory.getItems(includeInactive: true),
      _db
          .collectionGroup('stockMovements')
          .where('at', isGreaterThanOrEqualTo: Timestamp.fromDate(first))
          .where('at', isLessThan: Timestamp.fromDate(endExclusive))
          .get(),
    ]);
    final chartOrders = (results[0] as QuerySnapshot<Map<String, dynamic>>).docs
        .map(WashOrder.fromDoc)
        .toList(growable: false);
    final items = results[1] as List<InventoryItem>;
    final movements =
        (results[2] as QuerySnapshot<Map<String, dynamic>>).docs;

    final orders = chartOrders.where((order) {
      final createdAt = order.createdAt;
      return createdAt != null &&
          !createdAt.isBefore(first) &&
          createdAt.isBefore(endExclusive);
    }).toList()..sort((a, b) => b.createdAt!.compareTo(a.createdAt!));

    final bucket = _bucketFor(endExclusive.difference(chartStart).inDays);
    final buckets = _bucketStarts(chartStart, endExclusive, bucket);
    final revenueByBucket = {for (final point in buckets) point: 0};
    for (final order in chartOrders) {
      if (order.paymentStatus != PaymentStatus.paid) continue;
      final createdAt = order.createdAt;
      if (createdAt == null) continue;
      final key = _bucketStart(createdAt, bucket);
      if (revenueByBucket.containsKey(key)) {
        revenueByBucket[key] = revenueByBucket[key]! + order.total;
      }
    }

    final usedByItem = <String, double>{};
    for (final doc in movements) {
      final movement = StockMovement.fromDoc(doc);
      if (movement.reason != StockReason.order || movement.delta >= 0) {
        continue;
      }
      final itemId = doc.reference.parent.parent?.id;
      if (itemId == null) continue;
      usedByItem.update(itemId, (used) => used - movement.delta,
          ifAbsent: () => -movement.delta);
    }
    final supplies = <SupplyUse>[
      for (final item in items)
        if ((usedByItem[item.id] ?? 0) > 0)
          SupplyUse(
            name: item.name,
            category: item.category,
            amount: usedByItem[item.id]!,
          ),
    ];

    return SummaryData(
      start: first,
      end: last,
      trendStart: chartStart,
      orders: orders.length,
      loads: orders.fold(0, (acc, order) => acc + order.loads),
      cashCollected: orders
          .where((order) => order.paymentStatus == PaymentStatus.paid)
          .fold(0, (acc, order) => acc + order.total),
      cashDue: orders
          .where((order) => order.paymentStatus == PaymentStatus.unpaid)
          .fold(0, (acc, order) => acc + order.total),
      bucket: bucket,
      revenue: [
        for (final point in buckets)
          RevenuePoint(point, revenueByBucket[point] ?? 0),
      ],
      supplies: supplies,
      orderRows: orders,
    );
  }

  static RevenueBucket _bucketFor(int days) {
    if (days <= 14) return RevenueBucket.day;
    if (days <= 62) return RevenueBucket.week;
    return RevenueBucket.month;
  }

  static DateTime _bucketStart(DateTime date, RevenueBucket bucket) =>
      switch (bucket) {
        RevenueBucket.day => startOfDay(date),
        RevenueBucket.week => startOfWeek(date),
        RevenueBucket.month => startOfMonth(date),
      };

  static List<DateTime> _bucketStarts(
    DateTime start,
    DateTime endExclusive,
    RevenueBucket bucket,
  ) {
    final points = <DateTime>[];
    var cursor = _bucketStart(start, bucket);
    while (cursor.isBefore(endExclusive) && points.length < 400) {
      points.add(cursor);
      cursor = switch (bucket) {
        RevenueBucket.day => cursor.add(const Duration(days: 1)),
        RevenueBucket.week => cursor.add(const Duration(days: 7)),
        RevenueBucket.month => DateTime(cursor.year, cursor.month + 1),
      };
    }
    return points;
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
      buffer.writeln(
        [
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
        ].join(','),
      );
    }
    return buffer.toString();
  }
}
