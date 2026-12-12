import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';

class StaffException implements Exception {
  const StaffException(this.message);

  final String message;

  @override
  String toString() => message;
}

class StaffService {
  StaffService({FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _users =>
      _db.collection('users');

  Stream<List<AppUser>> watchUsers() => _users
      .orderBy('name')
      .snapshots()
      .map((snapshot) =>
          snapshot.docs.map(AppUser.fromDoc).toList(growable: false));

  Future<void> addStaff({
    required String name,
    required String email,
    required UserRole role,
  }) async {
    final normalized = email.trim().toLowerCase();
    if (name.trim().isEmpty) {
      throw const StaffException('Enter the staff name.');
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(normalized)) {
      throw const StaffException('Enter a valid email address.');
    }
    final existing = await _users.doc(normalized).get();
    if (existing.exists) {
      throw const StaffException('That email has already been added.');
    }
    await _users.doc(normalized).set({
      'name': name.trim(),
      'email': normalized,
      'role': userRoleValue(role),
      'active': true,
      'uid': null,
      'createdAt': Timestamp.fromDate(DateTime.now()),
    });
  }

  Future<void> setActive(AppUser user, bool active) async {
    await _users.doc(user.docId).update({'active': active});
  }

  Future<void> updateRole(AppUser user, UserRole role) async {
    await _users.doc(user.docId).update({'role': userRoleValue(role)});
  }
}
