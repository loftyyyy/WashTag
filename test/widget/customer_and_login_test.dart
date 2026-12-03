import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/settings_service.dart';
import 'package:washtag/features/auth/login_screen.dart';
import 'package:washtag/features/customer/customer_home_screen.dart';
import 'package:washtag/features/customer/not_found_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  group('BB-CUST001 customer home and no-login entry points', () {
    testWidgets('renders without auth and navigates to scan/upload/login',
        (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await seedSettings(db);
      final settings = SettingsService(firestore: db);
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const CustomerHomeScreen(),
          ),
          GoRoute(
            path: '/scan',
            builder: (context, state) =>
                const Scaffold(body: Text('Scan stub')),
          ),
          GoRoute(
            path: '/upload',
            builder: (context, state) =>
                const Scaffold(body: Text('Upload stub')),
          ),
          GoRoute(
            path: '/login',
            builder: (context, state) =>
                const Scaffold(body: Text('Login stub')),
          ),
        ],
      );

      await tester.pumpWidget(
        MultiProvider(
          providers: [Provider<SettingsService>.value(value: settings)],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Track your laundry'), findsOneWidget);
      expect(find.text('WashTag Laundry'), findsOneWidget);
      expect(find.text('Scan QR code'), findsOneWidget);
      expect(find.text('Upload QR code from gallery'), findsOneWidget);

      await tester.tap(find.text('Scan QR code'));
      await tester.pumpAndSettle();
      expect(find.text('Scan stub'), findsOneWidget);
    });

    testWidgets('upload button opens the upload route', (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await seedSettings(db);
      final settings = SettingsService(firestore: db);
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const CustomerHomeScreen(),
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
          providers: [Provider<SettingsService>.value(value: settings)],
          child: MaterialApp.router(
            theme: buildAppTheme(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Upload QR code from gallery'));
      await tester.pumpAndSettle();
      expect(find.text('Upload stub'), findsOneWidget);
    });
  });

  group('BB-CUST003 invalid or expired QR recovery', () {
    testWidgets('not-found screen offers scan and upload recovery',
        (tester) async {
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
            builder: (context, state) =>
                const Scaffold(body: Text('Scan stub')),
          ),
          GoRoute(
            path: '/upload',
            builder: (context, state) =>
                const Scaffold(body: Text('Upload stub')),
          ),
          GoRoute(
            path: '/',
            builder: (context, state) =>
                const Scaffold(body: Text('Home stub')),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(
          theme: buildAppTheme(),
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Order not found'), findsWidgets);
      expect(find.text('Scan again'), findsOneWidget);
      expect(find.text('Upload another image'), findsOneWidget);

      await tester.tap(find.text('Scan again'));
      await tester.pumpAndSettle();
      expect(find.text('Scan stub'), findsOneWidget);
    });
  });

  group('BB-STF001 staff login screen', () {
    testWidgets('shows validation and auth errors', (tester) async {
      usePhoneSurface(tester);
      final auth = mockAuth(signedIn: false);
      when(() => auth.errorMessage).thenReturn('Incorrect email or password.');
      await pumpScreen(
        tester,
        const LoginScreen(),
        providers: [Provider<AuthProvider>.value(value: auth)],
      );

      expect(find.text('Staff login'), findsOneWidget);
      expect(find.text('Incorrect email or password.'), findsOneWidget);
      expect(find.text('Continue with Google'), findsOneWidget);

      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your email.'), findsOneWidget);
      expect(find.text('Enter your password.'), findsOneWidget);
    });

    testWidgets('submits valid credentials to AuthProvider', (tester) async {
      usePhoneSurface(tester);
      final auth = mockAuth(signedIn: false);
      when(() => auth.signInWithEmail(any(), any()))
          .thenAnswer((_) async {});
      await pumpScreen(
        tester,
        const LoginScreen(),
        providers: [Provider<AuthProvider>.value(value: auth)],
      );

      await tester.enterText(
        find.byType(TextFormField).at(0),
        'staff@washtag.app',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'password');
      await tester.tap(find.text('Log in'));
      await tester.pumpAndSettle();

      verify(() => auth.signInWithEmail('staff@washtag.app', 'password'))
          .called(1);
    });
  });
}
