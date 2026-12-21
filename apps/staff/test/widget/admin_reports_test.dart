import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/report_service.dart';
import 'package:washtag/features/admin/admin_dashboard_screen.dart';
import 'package:washtag/features/reports/daily_summary_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  late FakeFirebaseFirestore db;
  late ReportService report;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await db
        .collection('orders')
        .doc('paid')
        .set(
          orderData(
            token: List.filled(32, 'a').join(),
            status: 'ready',
            paid: true,
            priceFinal: true,
            total: 175,
          ),
        );
    await db.doc('inventoryItems/detergent').set({
      'name': 'Laundry detergent',
      'category': 'detergent',
      'quantity': 900,
      'reorderLevel': 1000,
      'usagePerLoad': 100,
      'active': true,
    });
    await db
        .collection('inventoryItems')
        .doc('detergent')
        .collection('stockMovements')
        .doc('use')
        .set({
          'delta': -100.0,
          'reason': 'order',
          'at': Timestamp.fromDate(DateTime.now()),
        });
    report = ReportService(firestore: db);
  });

  group('BB-ADM001 dashboard and daily summary', () {
    testWidgets('daily summary shows metrics and export entry', (tester) async {
      usePhoneSurface(tester);
      final router = GoRouter(
        initialLocation: '/staff/summary',
        routes: [
          GoRoute(
            path: '/staff/summary',
            builder: (context, state) => const DailySummaryScreen(),
          ),
        ],
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            Provider<ReportService>.value(value: report),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cash collected'), findsOneWidget);
      expect(find.text('₱175'), findsWidgets);
      expect(find.text('Last 7 days revenue'), findsOneWidget);
      expect(find.text('Supplies used today'), findsOneWidget);
      expect(find.text('Export'), findsOneWidget);
    });

    testWidgets('admin dashboard shows today metrics and low stock', (
      tester,
    ) async {
      usePhoneSurface(tester);
      final router = GoRouter(
        initialLocation: '/admin',
        routes: [
          GoRoute(
            path: '/admin',
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: '/staff/summary',
            builder: (context, state) =>
                const Scaffold(body: Text('Summary stub')),
          ),
          GoRoute(
            path: '/admin/settings',
            builder: (context, state) =>
                const Scaffold(body: Text('Settings stub')),
          ),
          GoRoute(
            path: '/staff/inventory',
            builder: (context, state) =>
                const Scaffold(body: Text('Inventory stub')),
          ),
          GoRoute(
            path: '/staff/inventory/restock',
            builder: (context, state) =>
                Scaffold(body: Text('Restock stub ${state.extra}')),
          ),
        ],
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            Provider<ReportService>.value(value: report),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Orders today'), findsOneWidget);
      expect(find.text('Cash collected'), findsOneWidget);
      expect(find.text('Low stock'), findsWidgets);
      expect(find.text('Laundry detergent'), findsOneWidget);
      expect(find.text('Daily summary'), findsOneWidget);

      await tester.ensureVisible(find.text('Laundry detergent'));
      await tester.tap(find.text('Laundry detergent'));
      await tester.pumpAndSettle();
      expect(find.text('Restock stub detergent'), findsOneWidget);
    });

    testWidgets('admin dashboard survives a 320px viewport', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final router = GoRouter(
        initialLocation: '/admin',
        routes: [
          GoRoute(
            path: '/admin',
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: '/staff/summary',
            builder: (context, state) =>
                const Scaffold(body: Text('Summary stub')),
          ),
          GoRoute(
            path: '/admin/settings',
            builder: (context, state) =>
                const Scaffold(body: Text('Settings stub')),
          ),
          GoRoute(
            path: '/staff/inventory',
            builder: (context, state) =>
                const Scaffold(body: Text('Inventory stub')),
          ),
          GoRoute(
            path: '/admin/inventory-audit',
            builder: (context, state) =>
                const Scaffold(body: Text('Audit stub')),
          ),
        ],
      );
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<AuthProvider>.value(value: mockAuth(admin: true)),
            Provider<ReportService>.value(value: report),
          ],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Orders today'), findsOneWidget);
      expect(find.text('Cash collected'), findsOneWidget);
    });
  });
}
