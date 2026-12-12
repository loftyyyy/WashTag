import 'package:cloud_firestore/cloud_firestore.dart';

import '../utils/formatters.dart';

enum InventoryCategory { detergent, bleach, softener }

InventoryCategory inventoryCategoryFrom(Object? value) =>
    InventoryCategory.values.firstWhere(
      (category) => category.name == value,
      orElse: () => InventoryCategory.detergent,
    );

extension InventoryCategoryX on InventoryCategory {
  String get label => switch (this) {
    InventoryCategory.detergent => 'Detergent',
    InventoryCategory.bleach => 'Bleach',
    InventoryCategory.softener => 'Fabric softener',
  };

  String get unit => this == InventoryCategory.softener ? 'pack' : 'ml';
}

enum StockReason { order, restock, adjustment }

StockReason stockReasonFrom(Object? value) => StockReason.values.firstWhere(
  (reason) => reason.name == value,
  orElse: () => StockReason.adjustment,
);

extension StockReasonX on StockReason {
  String get label => switch (this) {
    StockReason.order => 'Order deduction',
    StockReason.restock => 'Restock',
    StockReason.adjustment => 'Adjustment',
  };
}

class InventoryItem {
  const InventoryItem({
    required this.id,
    required this.name,
    required this.category,
    required this.quantity,
    required this.reorderLevel,
    this.unitPrice,
    this.usagePerLoad,
    this.active = true,
  });

  final String id;
  final String name;
  final InventoryCategory category;
  final double quantity;
  final double reorderLevel;
  final int? unitPrice;
  final int? usagePerLoad;
  final bool active;

  String get unit => category.unit;
  bool get isLow => quantity <= reorderLevel;
  bool get isSoftener => category == InventoryCategory.softener;

  String get quantityLabel => isSoftener
      ? '${quantity.round()} pack${quantity.round() == 1 ? '' : 's'}'
      : formatMl(quantity);

  String get reorderLabel =>
      isSoftener ? '${reorderLevel.round()} packs' : formatMl(reorderLevel);

  /// 0..1 for the stock bar. Reorder level is drawn at one third.
  double get stockFraction {
    final ceiling = reorderLevel * 3;
    if (ceiling <= 0) return 0;
    return (quantity / ceiling).clamp(0, 1).toDouble();
  }

  factory InventoryItem.fromMap(String id, Map<String, dynamic> map) =>
      InventoryItem(
        id: id,
        name: map['name'] as String? ?? '',
        category: inventoryCategoryFrom(map['category']),
        quantity: (map['quantity'] as num?)?.toDouble() ?? 0,
        reorderLevel: (map['reorderLevel'] as num?)?.toDouble() ?? 0,
        unitPrice: (map['unitPrice'] as num?)?.round(),
        usagePerLoad: (map['usagePerLoad'] as num?)?.round(),
        active: map['active'] as bool? ?? true,
      );

  factory InventoryItem.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      InventoryItem.fromMap(doc.id, doc.data() ?? const {});

  Map<String, dynamic> toMap() => {
    'name': name,
    'category': category.name,
    'unit': unit,
    'quantity': quantity,
    'reorderLevel': reorderLevel,
    'unitPrice': unitPrice,
    'usagePerLoad': usagePerLoad,
    'active': active,
  };
}

class StockMovement {
  const StockMovement({
    required this.id,
    required this.delta,
    required this.reason,
    this.orderId,
    this.note,
    this.by,
    this.byEmail,
    this.byRole,
    this.at,
  });

  final String id;
  final double delta;
  final StockReason reason;
  final String? orderId;
  final String? note;

  /// Name of the staff member or admin who made the change.
  final String? by;
  final String? byEmail;
  final String? byRole;
  final DateTime? at;

  factory StockMovement.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final map = doc.data() ?? const <String, dynamic>{};
    return StockMovement(
      id: doc.id,
      delta: (map['delta'] as num?)?.toDouble() ?? 0,
      reason: stockReasonFrom(map['reason']),
      orderId: map['orderId'] as String?,
      note: map['note'] as String?,
      by: map['by'] as String?,
      byEmail: map['byEmail'] as String?,
      byRole: map['byRole'] as String?,
      at: (map['at'] as Timestamp?)?.toDate(),
    );
  }
}
