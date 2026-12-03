import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/services/settings_service.dart';
import 'package:washtag/features/customer/customer_home_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  group('NFN-004 / NFN-005 touch targets and layout resilience', () {
    testWidgets('primary customer action has a 44dp+ touch target',
        (tester) async {
      usePhoneSurface(tester);
      final db = FakeFirebaseFirestore();
      await seedSettings(db);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<SettingsService>.value(
              value: SettingsService(firestore: db),
            ),
          ],
          child: MaterialApp(
            theme: buildAppTheme(),
            home: const CustomerHomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final size = tester.getSize(
        find.widgetWithText(FilledButton, 'Scan QR code'),
      );
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('customer home survives 1.3x text scaling and a small screen',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final db = FakeFirebaseFirestore();
      await seedSettings(db);
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: MultiProvider(
            providers: [
              Provider<SettingsService>.value(
                value: SettingsService(firestore: db),
              ),
            ],
            child: MaterialApp(
              theme: buildAppTheme(),
              home: const CustomerHomeScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
    });
  });
}
