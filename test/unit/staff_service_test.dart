import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/models/app_user.dart';
import 'package:washtag/core/services/staff_service.dart';

const requirement = 'BB-ADM002';

void main() {
  late FakeFirebaseFirestore db;
  late StaffService service;

  setUp(() {
    db = FakeFirebaseFirestore();
    service = StaffService(firestore: db);
  });

  group('$requirement staff account management', () {
    test('adds a staff account keyed by lowercase email', () async {
      await service.addStaff(
        name: 'New Staff',
        email: 'New.Staff@Example.com',
        role: UserRole.staff,
      );
      final doc =
          await db.doc('users/new.staff@example.com').get();
      expect(doc.exists, isTrue);
      expect(doc.data()!['role'], 'staff');
      expect(doc.data()!['active'], isTrue);
    });

    test('rejects duplicate emails', () async {
      await service.addStaff(
        name: 'New Staff',
        email: 'new@example.com',
        role: UserRole.staff,
      );
      await expectLater(
        service.addStaff(
          name: 'Duplicate',
          email: 'new@example.com',
          role: UserRole.admin,
        ),
        throwsA(isA<StaffException>()),
      );
    });

    test('deactivate and reactivate update active status', () async {
      await db.doc('users/staff@example.com').set({
        'name': 'Staff',
        'email': 'staff@example.com',
        'role': 'staff',
        'active': true,
      });
      final user = AppUser.fromDoc(
        await db.doc('users/staff@example.com').get(),
      );

      await service.setActive(user, false);
      expect(
        (await db.doc('users/staff@example.com').get()).data()!['active'],
        isFalse,
      );
      await service.setActive(user, true);
      expect(
        (await db.doc('users/staff@example.com').get()).data()!['active'],
        isTrue,
      );
    });
  });
}
