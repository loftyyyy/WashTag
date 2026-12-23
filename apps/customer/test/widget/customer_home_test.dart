import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:washtag_customer/app/theme.dart';
import 'package:washtag_customer/core/services/settings_service.dart';
import 'package:washtag_customer/core/widgets/qr_code_icon.dart';
import 'package:washtag_customer/features/home/home_screen.dart';
import 'package:washtag_customer/features/tracking/not_found_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  testWidgets('home renders without auth and opens scan', (tester) async {
    usePhoneSurface(tester);
    final db = FakeFirebaseFirestore();
    await seedPublicShop(db);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/scan',
          builder: (context, state) => const Scaffold(body: Text('Scan stub')),
        ),
        GoRoute(
          path: '/upload',
          builder: (context, state) =>
              const Scaffold(body: Text('Upload stub')),
        ),
      ],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<SettingsService>.value(
            value: SettingsService(firestore: db),
          ),
        ],
        child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Track your laundry'), findsOneWidget);
    expect(find.text('WashTag Laundry'), findsOneWidget);
    expect(find.text('Scan QR code'), findsOneWidget);
    expect(find.text('Upload QR code from gallery'), findsOneWidget);
    final qrIcon = tester.widget<QrCodeIcon>(find.byType(QrCodeIcon));
    expect(qrIcon.size, 64);
    expect(qrIcon.color, AppColors.accent);
    expect(find.text('Shop staff? Log in'), findsOneWidget);

    await tester.tap(find.text('Scan QR code'));
    await tester.pumpAndSettle();
    expect(find.text('Scan stub'), findsOneWidget);
  });

  testWidgets('staff login link opens the staff web login', (tester) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    MethodCall? captured;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      captured = call;
      return true;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    usePhoneSurface(tester);
    final db = FakeFirebaseFirestore();
    await seedPublicShop(db);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<SettingsService>.value(
            value: SettingsService(firestore: db),
          ),
        ],
        child: MaterialApp(theme: buildAppTheme(), home: const HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Shop staff? Log in'));
    await tester.tap(find.text('Shop staff? Log in'));
    await tester.pumpAndSettle();

    expect(captured, isNotNull);
    expect(captured!.method, 'launch');
    expect(
      captured!.arguments.toString(),
      contains('https://washtag-b1212.web.app/login'),
    );
  });

  testWidgets('upload button opens the upload route', (tester) async {
    usePhoneSurface(tester);
    final db = FakeFirebaseFirestore();
    await seedPublicShop(db);
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const HomeScreen()),
        GoRoute(
          path: '/upload',
          builder: (context, state) =>
              const Scaffold(body: Text('Upload stub')),
        ),
      ],
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<SettingsService>.value(
            value: SettingsService(firestore: db),
          ),
        ],
        child: MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Upload QR code from gallery'));
    await tester.pumpAndSettle();
    expect(find.text('Upload stub'), findsOneWidget);
  });

  testWidgets('not-found screen offers scan and upload recovery', (
    tester,
  ) async {
    usePhoneSurface(tester);
    final router = GoRouter(
      initialLocation: '/not-found',
      routes: [
        GoRoute(
          path: '/not-found',
          builder: (context, state) => const NotFoundScreen(),
        ),
        GoRoute(
          path: '/scan',
          builder: (context, state) => const Scaffold(body: Text('Scan stub')),
        ),
        GoRoute(
          path: '/upload',
          builder: (context, state) =>
              const Scaffold(body: Text('Upload stub')),
        ),
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text('Home stub')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    );
    await tester.pumpAndSettle();

    expect(find.text('Order not found'), findsWidgets);
    expect(find.text('Scan again'), findsOneWidget);
    expect(find.text('Upload another image'), findsOneWidget);

    await tester.tap(find.text('Scan again'));
    await tester.pumpAndSettle();
    expect(find.text('Scan stub'), findsOneWidget);
  });
}
