import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/inventory.dart';
import '../models/order.dart';
import '../models/shop_settings.dart';
import '../models/tracking_order.dart';
import '../utils/date_validation.dart';
import '../utils/masking.dart';
import '../utils/token_parser.dart';
import 'pricing_service.dart';
import 'token_service.dart';

class OrderException implements Exception {
  const OrderException(this.message);

  final String message;

  @override
  String toString() => message;
}

class OrderService {
  OrderService({
    FirebaseFirestore? firestore,
    TrackingTokenService? tokenService,
  })  : _db = firestore ?? FirebaseFirestore.instance,
        _tokens = tokenService ?? TrackingTokenService();

  final FirebaseFirestore _db;
  final TrackingTokenService _tokens;

  Stream<List<WashOrder>> watchOrders({int limit = 200}) => _db
      .collection('orders')
      .orderBy('createdAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((snapshot) =>
          snapshot.docs.map(WashOrder.fromDoc).toList(growable: false));

  Stream<WashOrder?> watchOrder(String orderId) => _db
      .collection('orders')
      .doc(orderId)
      .snapshots()
      .map((doc) => doc.exists ? WashOrder.fromDoc(doc) : null);

  Future<WashOrder> getOrder(String orderId) async =>
      WashOrder.fromDoc(await _db.collection('orders').doc(orderId).get());

  Future<WashOrder?> findByTrackingToken(String token) async {
    final normalized = token.trim().toLowerCase();
    if (!isValidTrackingToken(normalized)) return null;
    final snapshot = await _db
        .collection('orders')
        .where('trackingToken', isEqualTo: normalized)
        .limit(1)
        .get();
    if (snapshot.docs.isEmpty) return null;
    return WashOrder.fromDoc(snapshot.docs.first);
  }

  Stream<List<StatusHistoryEntry>> watchHistory(String orderId) => _db
      .collection('orders')
      .doc(orderId)
      .collection('statusHistory')
      .orderBy('at', descending: false)
      .snapshots()
      .map((snapshot) =>
          snapshot.docs.map(StatusHistoryEntry.fromDoc).toList(growable: false));

  /// Creates the order, tracking doc, sequential number, inventory deductions
  /// and stock movements in one transaction.
  Future<CreatedOrder> createOrder({
    required String customerName,
    required String customerPhone,
    required double weightKg,
    required bool bleach,
    required bool foldPack,
    required List<SoftenerLine> softener,
    required DateTime estimatedReadyAt,
    required ShopSettings settings,
    required AppUser actor,
  }) async {
    if (customerName.trim().isEmpty) {
      throw const OrderException('Enter the customer name.');
    }
    if (weightKg <= 0) {
      throw const OrderException('Weight must be greater than zero.');
    }
    if (weightKg > 100) {
      throw const OrderException('Weight cannot exceed 100 kg.');
    }
    if (isPastPickup(estimatedReadyAt)) {
      throw const OrderException('Pickup estimate must be in the future.');
    }

    final token = _tokens.generate();
    final now = DateTime.now();
    final services = OrderServices(bleach: bleach, foldPack: foldPack);
    final price = PricingService.breakdown(
      weightKg: weightKg,
      settings: settings,
      bleach: bleach,
      foldPack: foldPack,
      softener: softener,
    );

    // Resolve which tracked items to deduct. Detergent and bleach have one
    // active item each; softener quantities follow the selected brands.
    final activeItems = await _db
        .collection('inventoryItems')
        .where('active', isEqualTo: true)
        .get();
    final items = activeItems.docs.map(InventoryItem.fromDoc).toList();
    InventoryItem? detergent;
    InventoryItem? bleachItem;
    for (final item in items) {
      if (item.category == InventoryCategory.detergent && detergent == null) {
        detergent = item;
      }
      if (item.category == InventoryCategory.bleach && bleachItem == null) {
        bleachItem = item;
      }
    }

    final orderRef = _db.collection('orders').doc();
    final counterRef = _db.collection('counters').doc('orders');

    return _db.runTransaction((transaction) async {
      final counterSnapshot = await transaction.get(counterRef);
      final orderNumber = counterSnapshot.exists
          ? ((counterSnapshot.data()?['next'] as num?)?.toInt() ?? 1001)
          : 1001;

      final deductionRefs = <DocumentReference<Map<String, dynamic>>>[];
      final deductionAmounts = <double>[];
      void addDeduction(DocumentReference<Map<String, dynamic>>? ref, double amount) {
        if (ref == null || amount <= 0) return;
        final index = deductionRefs.indexOf(ref);
        if (index >= 0) {
          deductionAmounts[index] += amount;
        } else {
          deductionRefs.add(ref);
          deductionAmounts.add(amount);
        }
      }

      addDeduction(
        detergent == null ? null : _db.collection('inventoryItems').doc(detergent.id),
        (detergent?.usagePerLoad ?? settings.detergentMlPerLoad) *
            price.loads.toDouble(),
      );
      if (bleach) {
        addDeduction(
          bleachItem == null
              ? null
              : _db.collection('inventoryItems').doc(bleachItem.id),
          (bleachItem?.usagePerLoad ?? settings.bleachMlPerLoad) *
              price.loads.toDouble(),
        );
      }
      for (final line in softener) {
        if (line.itemId == null) continue;
        addDeduction(
          _db.collection('inventoryItems').doc(line.itemId),
          line.qty.toDouble(),
        );
      }

      final deductionItems = <InventoryItem>[];
      final deductionQuantities = <double>[];
      for (var i = 0; i < deductionRefs.length; i++) {
        final snapshot = await transaction.get(deductionRefs[i]);
        if (!snapshot.exists) continue;
        deductionItems.add(InventoryItem.fromDoc(snapshot));
        deductionQuantities.add(deductionAmounts[i]);
      }

      final order = WashOrder(
        id: orderRef.id,
        orderNumber: orderNumber,
        customerName: customerName.trim(),
        customerPhone: customerPhone.trim(),
        weightKg: weightKg,
        loads: price.loads,
        services: services,
        softener: softener,
        washPrice: price.washPrice,
        addOnsPrice: price.addOnsPrice,
        softenerPrice: price.softenerPrice,
        estimatedTotal: price.estimatedTotal,
        extraFees: const [],
        total: price.total,
        priceFinal: false,
        paymentStatus: PaymentStatus.unpaid,
        status: OrderStatus.received,
        estimatedReadyAt: estimatedReadyAt,
        trackingToken: token,
        createdBy: actor.name,
        createdAt: now,
        updatedAt: now,
      );

      transaction.set(counterRef, {'next': orderNumber + 1}, SetOptions(merge: true));
      transaction.set(orderRef, order.toMap());
      transaction.set(
        orderRef.collection('statusHistory').doc(),
        {
          'status': OrderStatus.received.value,
          'changedBy': actor.name,
          'at': Timestamp.fromDate(now),
        },
      );
      transaction.set(
        _db.collection('tracking').doc(token),
        trackingData(order, settings),
      );

      for (var i = 0; i < deductionItems.length; i++) {
        final item = deductionItems[i];
        final amount = deductionQuantities[i];
        final newQuantity = (item.quantity - amount).clamp(0, double.infinity);
        transaction.update(
          _db.collection('inventoryItems').doc(item.id),
          {'quantity': newQuantity.toDouble()},
        );
        transaction.set(
          _db
              .collection('inventoryItems')
              .doc(item.id)
              .collection('stockMovements')
              .doc(),
          {
            'delta': -amount,
            'reason': StockReason.order.name,
            'orderId': orderRef.id,
            'note': 'Order #$orderNumber',
            'by': actor.name,
            'at': Timestamp.fromDate(now),
          },
        );
      }

      return CreatedOrder(
        orderId: orderRef.id,
        orderNumber: orderNumber,
        trackingToken: token,
        total: price.total,
      );
    });
  }

  Future<WashOrder> updateStatus({
    required String orderId,
    required OrderStatus newStatus,
    required AppUser actor,
  }) =>
      _mutate(
        orderId,
        (current) {
          if (newStatus == current.status) return current;
          if (newStatus.index < current.status.index && !actor.isAdmin) {
            throw const OrderException(
              'Only an admin can move an order backward.',
            );
          }
          if (newStatus == OrderStatus.claimed) {
            if (!current.priceFinal) {
              throw const OrderException(
                'Finalize the price before marking this order claimed.',
              );
            }
            if (current.paymentStatus != PaymentStatus.paid) {
              throw const OrderException(
                'Record the cash payment before marking this order claimed.',
              );
            }
          }
          return current.copyWith(
            status: newStatus,
            claimedAt: newStatus == OrderStatus.claimed
                ? DateTime.now()
                : current.claimedAt,
          );
        },
        recordHistory: true,
        changedBy: actor.name,
      );

  Future<WashOrder> saveFees({
    required String orderId,
    required List<ExtraFee> fees,
    required bool finalize,
  }) =>
      _mutate(orderId, (current) {
        if (current.priceFinal) {
          throw const OrderException('The price is final and locked.');
        }
        final feesTotal = fees.fold(0, (acc, fee) => acc + fee.amount);
        return current.copyWith(
          extraFees: fees,
          total: current.estimatedTotal + feesTotal,
          priceFinal: finalize,
        );
      });

  Future<WashOrder> finalizePrice(String orderId) => _mutate(orderId, (current) {
        if (current.priceFinal) return current;
        return current.copyWith(priceFinal: true);
      });

  Future<WashOrder> markPaid(String orderId) =>
      _mutate(orderId, (current) {
        if (!current.priceFinal) {
          throw const OrderException(
            'Finalize the price before recording payment.',
          );
        }
        if (current.paymentStatus == PaymentStatus.paid) return current;
        return current.copyWith(paymentStatus: PaymentStatus.paid);
      });

  Future<WashOrder> updateEstimatedReadyAt({
    required String orderId,
    required DateTime estimatedReadyAt,
  }) async {
    if (isPastPickup(estimatedReadyAt)) {
      throw const OrderException('Pickup estimate must be in the future.');
    }
    return _mutate(
      orderId,
      (current) => current.copyWith(estimatedReadyAt: estimatedReadyAt),
    );
  }

  Future<WashOrder> _mutate(
    String orderId,
    WashOrder Function(WashOrder current) change, {
    bool recordHistory = false,
    String changedBy = '',
  }) async {
    final orderRef = _db.collection('orders').doc(orderId);
    final settingsRef = _db.collection('settings').doc('shop');

    return _db.runTransaction((transaction) async {
      final orderSnapshot = await transaction.get(orderRef);
      if (!orderSnapshot.exists) {
        throw const OrderException('Order not found.');
      }
      final settingsSnapshot = await transaction.get(settingsRef);
      final current = WashOrder.fromDoc(orderSnapshot);
      final changed = change(current);
      final updated = changed.copyWith(updatedAt: DateTime.now());
      final settings = ShopSettings.fromDoc(settingsSnapshot);

      transaction.set(orderRef, updated.toMap());
      transaction.set(
        _db.collection('tracking').doc(updated.trackingToken),
        trackingData(updated, settings),
      );
      if (recordHistory && updated.status != current.status) {
        transaction.set(
          orderRef.collection('statusHistory').doc(),
          {
            'status': updated.status.value,
            'changedBy': changedBy,
            'at': Timestamp.fromDate(DateTime.now()),
          },
        );
      }
      return updated;
    });
  }

  /// The sanitized public copy stored at tracking/{token}.
  Map<String, dynamic> trackingData(WashOrder order, ShopSettings settings) => {
        'orderNumber': order.orderNumber,
        'firstName': order.firstName,
        'maskedPhone': maskPhone(order.customerPhone),
        'shopName': settings.shopName,
        'shopPhone': settings.shopPhone,
        'weightKg': order.weightKg,
        'loads': order.loads,
        'summary': PricingService.summary(
          services: order.services,
          softener: order.softener,
        ),
        'status': order.status.value,
        'estimatedReadyAt': order.estimatedReadyAt == null
            ? null
            : Timestamp.fromDate(order.estimatedReadyAt!),
        'estimatedTotal': order.estimatedTotal,
        'total': order.total,
        'priceFinal': order.priceFinal,
        'paymentNote': 'cash_at_pickup',
        'updatedAt': Timestamp.fromDate(order.updatedAt ?? DateTime.now()),
        'expiresAt': order.claimedAt == null
            ? null
            : Timestamp.fromDate(
                order.claimedAt!.add(const Duration(days: 3)),
              ),
      };
}

class TrackingService {
  TrackingService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<TrackingOrder?> watch(String token) => _db
      .collection('tracking')
      .doc(token)
      .snapshots()
      .map((doc) => doc.exists ? TrackingOrder.fromDoc(doc) : null);
}
