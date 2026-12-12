import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { staff, admin }

UserRole userRoleFrom(Object? value) =>
    value == 'admin' ? UserRole.admin : UserRole.staff;

String userRoleValue(UserRole role) =>
    role == UserRole.admin ? 'admin' : 'staff';

class AppUser {
  const AppUser({
    required this.name,
    required this.email,
    required this.role,
    required this.active,
    this.id,
    this.uid,
    this.createdAt,
  });

  /// Document id. Accounts are pre-registered by admin using the email.
  final String? id;
  final String? uid;
  final String name;
  final String email;
  final UserRole role;
  final bool active;
  final DateTime? createdAt;

  String get docId => id ?? email.toLowerCase();
  bool get isAdmin => role == UserRole.admin;

  factory AppUser.fromMap(String id, Map<String, dynamic> map) => AppUser(
        id: id,
        uid: map['uid'] as String?,
        name: (map['name'] as String?)?.trim() ?? '',
        email: (map['email'] as String?)?.trim().toLowerCase() ?? '',
        role: userRoleFrom(map['role']),
        active: map['active'] as bool? ?? false,
        createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
      );

  factory AppUser.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      AppUser.fromMap(doc.id, doc.data() ?? const {});

  Map<String, dynamic> toMap() => {
        'name': name,
        'email': email.toLowerCase(),
        'role': userRoleValue(role),
        'active': active,
        'uid': uid,
        'createdAt': createdAt == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(createdAt!),
      };
}
