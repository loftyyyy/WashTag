import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:washtag/core/services/auth_service.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUser extends Mock implements User {}

const requirement = 'BB-STF001 / BB-ADM002';

void main() {
  late MockFirebaseAuth auth;
  late FakeFirebaseFirestore db;
  late AuthService service;

  setUp(() async {
    auth = MockFirebaseAuth();
    when(() => auth.signOut()).thenAnswer((_) async {});
    db = FakeFirebaseFirestore();
    service = AuthService(auth: auth, firestore: db);
    await db.doc('users/staff@washtag.app').set({
      'name': 'Staff User',
      'email': 'staff@washtag.app',
      'role': 'staff',
      'active': true,
      'uid': null,
    });
    await db.doc('users/inactive@washtag.app').set({
      'name': 'Inactive User',
      'email': 'inactive@washtag.app',
      'role': 'staff',
      'active': false,
      'uid': null,
    });
  });

  MockUser user(String email, {String uid = 'uid-1'}) {
    final mock = MockUser();
    when(() => mock.email).thenReturn(email);
    when(() => mock.uid).thenReturn(uid);
    return mock;
  }

  group('$requirement staff account authorization', () {
    test('active pre-registered staff is accepted', () async {
      final profile = await service.resolveProfile(
        user('staff@washtag.app'),
      );
      expect(profile.role.name, 'staff');
      expect(profile.active, isTrue);
      expect(profile.uid, 'uid-1');
    });

    test('unregistered account is signed out with a clear error', () async {
      await expectLater(
        service.resolveProfile(user('unknown@washtag.app')),
        throwsA(
          isA<AuthFailure>().having(
            (error) => error.message,
            'message',
            contains('not registered as staff'),
          ),
        ),
      );
      verify(() => auth.signOut()).called(1);
    });

    test('deactivated account is denied', () async {
      await expectLater(
        service.resolveProfile(user('inactive@washtag.app')),
        throwsA(
          isA<AuthFailure>().having(
            (error) => error.message,
            'message',
            contains('deactivated'),
          ),
        ),
      );
      verify(() => auth.signOut()).called(1);
    });

    test('account without an email is denied', () async {
      final noEmail = MockUser();
      when(() => noEmail.email).thenReturn(null);
      when(() => noEmail.uid).thenReturn('uid-x');
      await expectLater(
        service.resolveProfile(noEmail),
        throwsA(isA<AuthFailure>()),
      );
      verify(() => auth.signOut()).called(1);
    });
  });
}
