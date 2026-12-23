import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/inventory_service.dart';
import 'package:washtag/core/services/settings_service.dart';
import 'package:washtag/features/admin/settings_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  group('BB-ADM003 admin settings display and edit entry points', () {
    testWidgets('shows shop, pricing, brands, usage and presets',
        (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await seedSettings(db);
      await seedInventory(db);
      final router = GoRouter(
        initialLocation: '/admin/settings',
        routes: [
          GoRoute(
            path: '/admin/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/admin/staff',
            builder: (context, state) =>
                const Scaffold(body: Text('Staff stub')),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            Provider<SettingsProvider>.value(value: mockSettings()),
            Provider<InventoryService>.value(
              value: InventoryService(firestore: db),
            ),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Shop name'), findsOneWidget);
      expect(find.text('Service prices'), findsOneWidget);
      expect(find.text('Softener brands'), findsOneWidget);
      expect(find.text('Downy'), findsOneWidget);
      expect(find.text('Usage rules and turnaround'), findsOneWidget);
      expect(find.text('Extra fee presets'), findsOneWidget);
      expect(find.text('Log out'), findsOneWidget);
    });

    testWidgets('shop editor rejects a malformed phone number',
        (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await seedSettings(db);
      await seedInventory(db);
      final router = GoRouter(
        initialLocation: '/admin/settings',
        routes: [
          GoRoute(
            path: '/admin/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/admin/staff',
            builder: (context, state) =>
                const Scaffold(body: Text('Staff stub')),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            Provider<SettingsProvider>.value(value: mockSettings()),
            Provider<InventoryService>.value(
              value: InventoryService(firestore: db),
            ),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Edit').first);
      await tester.pumpAndSettle();
      expect(find.text('Shop details'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).last, '123');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter a valid shop phone.'), findsOneWidget);
    });

    testWidgets('deleting a fee preset asks for confirmation', (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await seedSettings(db);
      await seedInventory(db);
      final auth = mockAuth(admin: true);
      final provider = SettingsProvider(
        SettingsService(firestore: db),
        auth,
      );
      addTearDown(provider.dispose);
      final router = GoRouter(
        initialLocation: '/admin/settings',
        routes: [
          GoRoute(
            path: '/admin/settings',
            builder: (context, state) => const SettingsScreen(),
          ),
          GoRoute(
            path: '/admin/staff',
            builder: (context, state) =>
                const Scaffold(body: Text('Staff stub')),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: auth),
            ChangeNotifierProvider<SettingsProvider>.value(value: provider),
            Provider<InventoryService>.value(
              value: InventoryService(firestore: db),
            ),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Delete preset').first);
      await tester.pumpAndSettle();
      expect(find.text('Delete Thick items drying fee?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Thick items drying fee'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete preset').first);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Thick items drying fee'), findsNothing);
      expect(find.text('Jeans / denim'), findsOneWidget);
    });
  });
}
