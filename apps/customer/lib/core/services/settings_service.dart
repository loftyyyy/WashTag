import 'package:cloud_firestore/cloud_firestore.dart';

class SettingsService {
  SettingsService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<Map<String, dynamic>?> watchPublicShop() =>
      _db.collection('public').doc('shop').snapshots().map((doc) => doc.data());
}
