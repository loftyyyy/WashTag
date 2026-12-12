import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:washtag_customer/app/theme.dart';
import 'package:washtag_customer/core/services/settings_service.dart';
import 'package:washtag_customer/features/home/home_screen.dart';

import '../helpers/fixtures.dart';

void main() {
  testWidgets('primary customer action has a 44dp+ touch target', (
    tester,
  ) async {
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

    final size = tester.getSize(
      find.widgetWithText(FilledButton, 'Scan QR code'),
    );
    expect(size.height, greaterThanOrEqualTo(44));
    expect(size.height, greaterThanOrEqualTo(48));
  });

  testWidgets('home survives 1.3x text scaling and a small screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final db = FakeFirebaseFirestore();
    await seedPublicShop(db);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: MultiProvider(
          providers: [
            Provider<SettingsService>.value(
              value: SettingsService(firestore: db),
            ),
          ],
          child: MaterialApp(theme: buildAppTheme(), home: const HomeScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });
}
