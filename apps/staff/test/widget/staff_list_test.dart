import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/staff_service.dart';
import 'package:washtag/features/admin/staff_list_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  group('BB-ADM002 staff account list', () {
    testWidgets('shows staff, admin roles and inactive state', (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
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
            Provider<StaffService>.value(
              value: StaffService(firestore: db),
            ),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Active Staff'), findsOneWidget);
      expect(find.text('Shop Admin'), findsOneWidget);
      expect(find.text('Inactive Staff'), findsOneWidget);
      expect(find.text('Admin'), findsOneWidget);
      expect(find.text('Inactive'), findsOneWidget);
      expect(find.text('Add staff'), findsOneWidget);
    });
  });
}
