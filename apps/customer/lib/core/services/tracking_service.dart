import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/tracking_order.dart';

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
