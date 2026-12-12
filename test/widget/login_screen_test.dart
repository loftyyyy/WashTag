import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/features/auth/staff_login_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  group('BB-STF001 staff login screen', () {
    testWidgets('shows validation and auth errors', (tester) async {
      usePhoneSurface(tester);
      final auth = mockAuth(signedIn: false);
      when(() => auth.errorMessage).thenReturn('Incorrect email or password.');
      await pumpScreen(
        tester,
        const StaffLoginScreen(),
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
      when(() => auth.signInWithEmail(any(), any())).thenAnswer((_) async {});
      await pumpScreen(
        tester,
        const StaffLoginScreen(),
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
