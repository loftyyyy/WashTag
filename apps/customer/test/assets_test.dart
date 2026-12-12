import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag_customer/app/splash_screen.dart';
import 'package:washtag_customer/app/theme.dart';
import 'package:washtag_customer/core/widgets/app_logo.dart';

void main() {
  testWidgets('header logo uses the bundled mark asset', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const AppLogo()),
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect((image.image as AssetImage).assetName, 'assets/logo/Logo@1x.png');
  });

  testWidgets('splash uses the bundled tagline asset', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const SplashScreen()),
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      'assets/logo/LogoWithTagLine@2x.png',
    );
  });
}
