import 'package:cloud_firestore/cloud_firestore.dart';

enum TrackingStatus { received, washing, drying, ready, claimed }

extension TrackingStatusX on TrackingStatus {
  String get label => switch (this) {
    TrackingStatus.received => 'Received',
    TrackingStatus.washing => 'Washing',
    TrackingStatus.drying => 'Drying',
    TrackingStatus.ready => 'Ready for pickup',
    TrackingStatus.claimed => 'Claimed',
  };
}

TrackingStatus trackingStatusFrom(Object? value) =>
    TrackingStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => TrackingStatus.received,
    );

class TrackingOrder {
  const TrackingOrder({
    required this.orderNumber,
    required this.firstName,
    required this.maskedPhone,
    required this.shopName,
    required this.shopPhone,
    required this.weightKg,
    required this.loads,
    required this.summary,
    required this.status,
    required this.estimatedReadyAt,
    required this.estimatedTotal,
    required this.total,
    required this.priceFinal,
    required this.paymentNote,
    required this.updatedAt,
    required this.expiresAt,
  });

  final int orderNumber;
  final String firstName;
  final String maskedPhone;
  final String shopName;
  final String shopPhone;
  final double weightKg;
  final int loads;
  final String summary;
  final TrackingStatus status;
  final DateTime? estimatedReadyAt;
  final int estimatedTotal;
  final int total;
  final bool priceFinal;
  final String paymentNote;
  final DateTime? updatedAt;
  final DateTime? expiresAt;

  factory TrackingOrder.fromMap(Map<String, dynamic> map) => TrackingOrder(
    orderNumber: (map['orderNumber'] as num?)?.round() ?? 0,
    firstName: map['firstName'] as String? ?? '',
    maskedPhone: map['maskedPhone'] as String? ?? '',
    shopName: map['shopName'] as String? ?? '',
    shopPhone: map['shopPhone'] as String? ?? '',
    weightKg: (map['weightKg'] as num?)?.toDouble() ?? 0,
    loads: (map['loads'] as num?)?.round() ?? 0,
    summary: map['summary'] as String? ?? '',
    status: trackingStatusFrom(map['status']),
    estimatedReadyAt: (map['estimatedReadyAt'] as Timestamp?)?.toDate(),
    estimatedTotal: (map['estimatedTotal'] as num?)?.round() ?? 0,
    total: (map['total'] as num?)?.round() ?? 0,
    priceFinal: map['priceFinal'] as bool? ?? false,
    paymentNote: map['paymentNote'] as String? ?? 'cash_at_pickup',
    updatedAt: (map['updatedAt'] as Timestamp?)?.toDate(),
    expiresAt: (map['expiresAt'] as Timestamp?)?.toDate(),
  );

  factory TrackingOrder.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      TrackingOrder.fromMap(doc.data() ?? const {});

  bool get isExpired {
    final expiry = expiresAt;
    return expiry != null && !expiry.isAfter(DateTime.now());
  }

  String get totalLabel => priceFinal ? 'Total' : 'Estimated total';
  int get displayTotal => priceFinal ? total : estimatedTotal;
}
