import 'package:cloud_firestore/cloud_firestore.dart';

enum OrderStatus { received, washing, drying, ready, claimed }

extension OrderStatusX on OrderStatus {
  String get value => name;

  String get label => switch (this) {
        OrderStatus.received => 'Received',
        OrderStatus.washing => 'Washing',
        OrderStatus.drying => 'Drying',
        OrderStatus.ready => 'Ready for pickup',
        OrderStatus.claimed => 'Claimed',
      };

  String get shortLabel => switch (this) {
        OrderStatus.received => 'Received',
        OrderStatus.washing => 'Washing',
        OrderStatus.drying => 'Drying',
        OrderStatus.ready => 'Ready',
        OrderStatus.claimed => 'Claimed',
      };

  OrderStatus? get next => switch (this) {
        OrderStatus.received => OrderStatus.washing,
        OrderStatus.washing => OrderStatus.drying,
        OrderStatus.drying => OrderStatus.ready,
        OrderStatus.ready => OrderStatus.claimed,
        OrderStatus.claimed => null,
      };
}

OrderStatus orderStatusFrom(Object? value) => OrderStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => OrderStatus.received,
    );

enum PaymentStatus { unpaid, paid }

PaymentStatus paymentStatusFrom(Object? value) =>
    value == 'paid' ? PaymentStatus.paid : PaymentStatus.unpaid;

String paymentStatusValue(PaymentStatus status) => status.name;

class OrderServices {
  const OrderServices({
    this.washDry = true,
    this.bleach = false,
    this.foldPack = false,
  });

  final bool washDry;
  final bool bleach;
  final bool foldPack;

  factory OrderServices.fromMap(Map<String, dynamic>? map) => OrderServices(
        washDry: map?['washDry'] as bool? ?? true,
        bleach: map?['bleach'] as bool? ?? false,
        foldPack: map?['foldPack'] as bool? ?? false,
      );

  Map<String, dynamic> toMap() =>
      {'washDry': washDry, 'bleach': bleach, 'foldPack': foldPack};
}

class SoftenerLine {
  const SoftenerLine({
    this.itemId,
    required this.brandName,
    required this.qty,
    required this.unitPrice,
  });

  final String? itemId;
  final String brandName;
  final int qty;
  final int unitPrice;

  int get total => qty * unitPrice;

  factory SoftenerLine.fromMap(Map<String, dynamic> map) => SoftenerLine(
        itemId: map['itemId'] as String?,
        brandName: map['brandName'] as String? ?? '',
        qty: (map['qty'] as num?)?.round() ?? 0,
        unitPrice: (map['unitPrice'] as num?)?.round() ?? 0,
      );

  Map<String, dynamic> toMap() => {
        'itemId': itemId,
        'brandName': brandName,
        'qty': qty,
        'unitPrice': unitPrice,
      };
}

class ExtraFee {
  const ExtraFee({required this.label, required this.amount});

  final String label;
  final int amount;

  factory ExtraFee.fromMap(Map<String, dynamic> map) => ExtraFee(
        label: map['label'] as String? ?? '',
        amount: (map['amount'] as num?)?.round() ?? 0,
      );

  Map<String, dynamic> toMap() => {'label': label, 'amount': amount};
}

class WashOrder {
  const WashOrder({
    required this.id,
    required this.orderNumber,
    required this.customerName,
    required this.customerPhone,
    required this.weightKg,
    required this.loads,
    required this.services,
    required this.softener,
    required this.washPrice,
    required this.addOnsPrice,
    required this.softenerPrice,
    required this.estimatedTotal,
    required this.extraFees,
    required this.total,
    required this.priceFinal,
    required this.paymentStatus,
    required this.status,
    required this.estimatedReadyAt,
    required this.trackingToken,
    required this.createdBy,
    this.createdAt,
    this.updatedAt,
    this.claimedAt,
  });

  final String id;
  final int orderNumber;
  final String customerName;
  final String customerPhone;
  final double weightKg;
  final int loads;
  final OrderServices services;
  final List<SoftenerLine> softener;
  final int washPrice;
  final int addOnsPrice;
  final int softenerPrice;
  final int estimatedTotal;
  final List<ExtraFee> extraFees;
  final int total;
  final bool priceFinal;
  final PaymentStatus paymentStatus;
  final OrderStatus status;
  final DateTime? estimatedReadyAt;
  final String trackingToken;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? claimedAt;

  int get extraFeesTotal =>
      extraFees.fold(0, (acc, fee) => acc + fee.amount);

  bool get isOverdue =>
      status != OrderStatus.ready &&
      status != OrderStatus.claimed &&
      estimatedReadyAt != null &&
      estimatedReadyAt!.isBefore(DateTime.now());

  String get firstName {
    final trimmed = customerName.trim();
    if (trimmed.isEmpty) return 'there';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  WashOrder copyWith({
    OrderStatus? status,
    List<ExtraFee>? extraFees,
    int? total,
    bool? priceFinal,
    PaymentStatus? paymentStatus,
    DateTime? estimatedReadyAt,
    DateTime? updatedAt,
    DateTime? claimedAt,
    bool clearClaimedAt = false,
  }) =>
      WashOrder(
        id: id,
        orderNumber: orderNumber,
        customerName: customerName,
        customerPhone: customerPhone,
        weightKg: weightKg,
        loads: loads,
        services: services,
        softener: softener,
        washPrice: washPrice,
        addOnsPrice: addOnsPrice,
        softenerPrice: softenerPrice,
        estimatedTotal: estimatedTotal,
        extraFees: extraFees ?? this.extraFees,
        total: total ?? this.total,
        priceFinal: priceFinal ?? this.priceFinal,
        paymentStatus: paymentStatus ?? this.paymentStatus,
        status: status ?? this.status,
        estimatedReadyAt: estimatedReadyAt ?? this.estimatedReadyAt,
        trackingToken: trackingToken,
        createdBy: createdBy,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        claimedAt: clearClaimedAt ? null : (claimedAt ?? this.claimedAt),
      );

  factory WashOrder.fromMap(String id, Map<String, dynamic> map) => WashOrder(
        id: id,
        orderNumber: (map['orderNumber'] as num?)?.round() ?? 0,
        customerName: map['customerName'] as String? ?? '',
        customerPhone: map['customerPhone'] as String? ?? '',
        weightKg: (map['weightKg'] as num?)?.toDouble() ?? 0,
        loads: (map['loads'] as num?)?.round() ?? 0,
        services: OrderServices.fromMap(
          (map['services'] as Map?)?.cast<String, dynamic>(),
        ),
        softener: (map['softener'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .map(SoftenerLine.fromMap)
                .toList() ??
            const [],
        washPrice: (map['washPrice'] as num?)?.round() ?? 0,
        addOnsPrice: (map['addOnsPrice'] as num?)?.round() ?? 0,
        softenerPrice: (map['softenerPrice'] as num?)?.round() ?? 0,
        estimatedTotal: (map['estimatedTotal'] as num?)?.round() ?? 0,
        extraFees: (map['extraFees'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .map(ExtraFee.fromMap)
                .toList() ??
            const [],
        total: (map['total'] as num?)?.round() ?? 0,
        priceFinal: map['priceFinal'] as bool? ?? false,
        paymentStatus: paymentStatusFrom(map['paymentStatus']),
        status: orderStatusFrom(map['status']),
        estimatedReadyAt:
            (map['estimatedReadyAt'] as Timestamp?)?.toDate(),
        trackingToken: map['trackingToken'] as String? ?? '',
        createdBy: map['createdBy'] as String? ?? '',
        createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
        updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
        claimedAt: (map['claimedAt'] as Timestamp?)?.toDate(),
      );

  factory WashOrder.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      WashOrder.fromMap(doc.id, doc.data() ?? const {});

  Map<String, dynamic> toMap() => {
        'orderNumber': orderNumber,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'weightKg': weightKg,
        'loads': loads,
        'services': services.toMap(),
        'softener': softener.map((line) => line.toMap()).toList(),
        'washPrice': washPrice,
        'addOnsPrice': addOnsPrice,
        'softenerPrice': softenerPrice,
        'estimatedTotal': estimatedTotal,
        'extraFees': extraFees.map((fee) => fee.toMap()).toList(),
        'total': total,
        'priceFinal': priceFinal,
        'paymentStatus': paymentStatusValue(paymentStatus),
        'status': status.value,
        'estimatedReadyAt': estimatedReadyAt == null
            ? null
            : Timestamp.fromDate(estimatedReadyAt!),
        'trackingToken': trackingToken,
        'createdBy': createdBy,
        'createdAt': createdAt == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(createdAt!),
        'updatedAt': FieldValue.serverTimestamp(),
        'claimedAt':
            claimedAt == null ? null : Timestamp.fromDate(claimedAt!),
      };
}

class StatusHistoryEntry {
  const StatusHistoryEntry({
    required this.status,
    required this.changedBy,
    this.at,
  });

  final OrderStatus status;
  final String changedBy;
  final DateTime? at;

  factory StatusHistoryEntry.fromDoc(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) =>
      StatusHistoryEntry(
        status: orderStatusFrom(doc.data()?['status']),
        changedBy: doc.data()?['changedBy'] as String? ?? '',
        at: (doc.data()?['at'] as Timestamp?)?.toDate(),
      );
}

class CreatedOrder {
  const CreatedOrder({
    required this.orderId,
    required this.orderNumber,
    required this.trackingToken,
    required this.total,
  });

  final String orderId;
  final int orderNumber;
  final String trackingToken;
  final int total;
}
