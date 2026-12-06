import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/app/splash_screen.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/widgets/app_logo.dart';

void main() {
  testWidgets('header logo uses the bundled mark asset', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const AppLogo()),
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      'assets/logo/washtag_mark.png',
    );
  });

  testWidgets('splash uses the bundled tagline asset', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const SplashScreen()),
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect(
      (image.image as AssetImage).assetName,
      'assets/logo/washtag.png',
    );
  });
}
