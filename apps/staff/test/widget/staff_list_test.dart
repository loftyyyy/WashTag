import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/models/app_user.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/staff_service.dart';
import 'package:washtag/features/admin/staff_list_screen.dart';

import '../helpers/fixtures.dart';

class _FlakyStaffService extends StaffService {
  _FlakyStaffService(this.fail) : super(firestore: FakeFirebaseFirestore());

  bool fail;

  @override
  Stream<List<AppUser>> watchUsers() => fail
      ? Stream.error(Exception('offline'))
      : Stream.value(const <AppUser>[]);
}

Future<void> _seedStaff(FakeFirebaseFirestore db) async {
  await db.doc('users/active@washtag.app').set({
    'name': 'Active Staff',
    'email': 'active@washtag.app',
    'role': 'staff',
    'active': true,
  });
  await db.doc('users/admin@washtag.app').set({
    'name': 'Shop Admin',
    'email': 'admin@washtag.app',
    'role': 'admin',
    'active': true,
  });
  await db.doc('users/off@washtag.app').set({
    'name': 'Inactive Staff',
    'email': 'off@washtag.app',
    'role': 'staff',
    'active': false,
  });
}

Future<void> _pumpStaffList(
  WidgetTester tester,
  FakeFirebaseFirestore db,
) async {
  usePhoneSurface(tester);
  final router = GoRouter(
    initialLocation: '/admin/staff',
    routes: [
      GoRoute(
        path: '/admin/staff',
        builder: (context, state) => const StaffListScreen(),
      ),
      GoRoute(
        path: '/admin/staff/new',
        builder: (context, state) =>
            const Scaffold(body: Text('Add staff stub')),
      ),
    ],
  );

  await tester.pumpWidget(
    MultiProvider(
      providers: [
        Provider<AuthProvider>.value(value: mockAuth(admin: true)),
        Provider<StaffService>.value(value: StaffService(firestore: db)),
      ],
      child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('BB-ADM002 staff account list', () {
    testWidgets('shows staff, admin roles and inactive state', (tester) async {
      final db = FakeFirebaseFirestore();
      await _seedStaff(db);
      await _pumpStaffList(tester, db);

      expect(find.text('Active Staff'), findsOneWidget);
      expect(find.text('Shop Admin'), findsOneWidget);
      expect(find.text('Inactive Staff'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('Add staff'), findsOneWidget);
    });

    testWidgets('deactivating an active user asks for confirmation', (
      tester,
    ) async {
      final db = FakeFirebaseFirestore();
      await _seedStaff(db);
      await _pumpStaffList(tester, db);

      await tester.tap(find.text('Deactivate'));
      await tester.pumpAndSettle();
      expect(find.text('Deactivate Active Staff?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        (await db.doc('users/active@washtag.app').get()).data()!['active'],
        isTrue,
      );

      await tester.tap(find.text('Deactivate'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Deactivate'));
      await tester.pumpAndSettle();
      expect(
        (await db.doc('users/active@washtag.app').get()).data()!['active'],
        isFalse,
      );
    });

    testWidgets('reactivating an inactive user asks for confirmation', (
      tester,
    ) async {
      final db = FakeFirebaseFirestore();
      await _seedStaff(db);
      await _pumpStaffList(tester, db);

      await tester.tap(find.text('Reactivate'));
      await tester.pumpAndSettle();
      expect(find.text('Reactivate Inactive Staff?'), findsOneWidget);
      expect(find.text('Deactivate Inactive Staff?'), findsNothing);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        (await db.doc('users/off@washtag.app').get()).data()!['active'],
        isFalse,
      );

      await tester.tap(find.text('Reactivate'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Reactivate'));
      await tester.pumpAndSettle();
      expect(
        (await db.doc('users/off@washtag.app').get()).data()!['active'],
        isTrue,
      );
    });

    testWidgets('staff list error shows retry and loads after retry', (
      tester,
    ) async {
      usePhoneSurface(tester);
      final staff = _FlakyStaffService(true);
      final router = GoRouter(
        initialLocation: '/admin/staff',
        routes: [
          GoRoute(
            path: '/admin/staff',
            builder: (context, state) => const StaffListScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            Provider<StaffService>.value(value: staff),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not load staff accounts.'), findsOneWidget);
      expect(find.text('No staff accounts'), findsNothing);

      staff.fail = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('No staff accounts'), findsOneWidget);
    });
  });
}
