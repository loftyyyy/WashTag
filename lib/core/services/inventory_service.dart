import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/inventory.dart';

class InventoryException implements Exception {
  const InventoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

class InventoryService {
  InventoryService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _items =>
      _db.collection('inventoryItems');

  Stream<List<InventoryItem>> watchItems() => _items
      .where('active', isEqualTo: true)
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map(InventoryItem.fromDoc)
          .toList(growable: false)
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())));

  Future<List<InventoryItem>> getItems() async {
    final snapshot = await _items.where('active', isEqualTo: true).get();
    return snapshot.docs.map(InventoryItem.fromDoc).toList(growable: false);
  }

  Stream<InventoryItem?> watchItem(String itemId) => _items
      .doc(itemId)
      .snapshots()
      .map((doc) => doc.exists ? InventoryItem.fromDoc(doc) : null);

  Stream<List<StockMovement>> watchMovements(String itemId, {int limit = 50}) =>
      _items
          .doc(itemId)
          .collection('stockMovements')
          .orderBy('at', descending: true)
          .limit(limit)
          .snapshots()
          .map((snapshot) => snapshot.docs
              .map(StockMovement.fromDoc)
              .toList(growable: false));

  Future<void> restock({
    required String itemId,
    required double quantity,
    required String note,
    required AppUser actor,
  }) async {
    if (quantity <= 0) {
      throw const InventoryException('Quantity added must be greater than zero.');
    }
    final itemRef = _items.doc(itemId);
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(itemRef);
      if (!snapshot.exists) {
        throw const InventoryException('Item not found.');
      }
      final item = InventoryItem.fromDoc(snapshot);
      transaction.update(itemRef, {'quantity': item.quantity + quantity});
      _writeMovement(
        transaction,
        itemRef,
        delta: quantity,
        reason: StockReason.restock,
        note: note,
        actor: actor,
      );
    });
  }

  Future<void> adjust({
    required String itemId,
    required double newQuantity,
    required String note,
    required AppUser actor,
  }) async {
    if (newQuantity < 0) {
      throw const InventoryException('Count cannot be negative.');
    }
    final itemRef = _items.doc(itemId);
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(itemRef);
      if (!snapshot.exists) {
        throw const InventoryException('Item not found.');
      }
      final item = InventoryItem.fromDoc(snapshot);
      transaction.update(itemRef, {'quantity': newQuantity});
      _writeMovement(
        transaction,
        itemRef,
        delta: newQuantity - item.quantity,
        reason: StockReason.adjustment,
        note: note.isEmpty ? 'Physical count' : note,
        actor: actor,
      );
    });
  }

  Future<String> createItem({
    required InventoryItem item,
    required double initialQuantity,
    required AppUser actor,
  }) async {
    final itemRef = _items.doc();
    await _db.runTransaction((transaction) async {
      transaction.set(itemRef, {
        ...item.toMap(),
        'quantity': initialQuantity,
        'active': true,
      });
      if (initialQuantity > 0) {
        _writeMovement(
          transaction,
          itemRef,
          delta: initialQuantity,
          reason: StockReason.restock,
          note: 'Initial stock',
          actor: actor,
          at: DateTime.now(),
        );
      }
    });
    return itemRef.id;
  }

  /// Metadata only; quantity changes must use restock or adjust.
  Future<void> updateItem(
    String itemId, {
    String? name,
    double? reorderLevel,
    int? unitPrice,
    int? usagePerLoad,
    bool? active,
  }) async {
    final data = <String, dynamic>{};
    if (name != null) data['name'] = name;
    if (reorderLevel != null) data['reorderLevel'] = reorderLevel;
    if (unitPrice != null) data['unitPrice'] = unitPrice;
    if (usagePerLoad != null) data['usagePerLoad'] = usagePerLoad;
    if (active != null) data['active'] = active;
    if (data.isEmpty) return;
    await _items.doc(itemId).update(data);
  }

  void _writeMovement(
    Transaction transaction,
    DocumentReference<Map<String, dynamic>> itemRef, {
    required double delta,
    required StockReason reason,
    required String note,
    required AppUser actor,
    DateTime? at,
  }) {
    transaction.set(
      itemRef.collection('stockMovements').doc(),
      {
        'delta': delta,
        'reason': reason.name,
        if (reason == StockReason.order) 'orderId': null,
        'note': note,
        'by': actor.name,
        'at': Timestamp.fromDate(at ?? DateTime.now()),
      },
    );
  }
}
