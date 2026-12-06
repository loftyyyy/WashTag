import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/features/customer/scan_screen.dart';
import 'package:washtag/features/customer/upload_screen.dart';

import '../helpers/fixtures.dart';

/// Real bundled PNG so Image.file can decode during the upload widget test.
File _qrImage() => File('assets/logo/washtag.png');

void main() {
  group('BB-CUST001 no-login camera scan', () {
    testWidgets('valid scan navigates without auth', (tester) async {
      usePhoneSurface(tester);
      final router = GoRouter(
        initialLocation: '/scan',
        routes: [
          GoRoute(
            path: '/scan',
            builder: (context, state) => ScanScreen(
              scannerBuilder: (context, onDetect) => Center(
                child: TextButton(
                  key: const Key('customer-scan-valid'),
                  onPressed: () =>
                      onDetect('https://washtag.app/t/$testToken'),
                  child: const Text('scan'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/track/:token',
            builder: (context, state) => Scaffold(
              body: Text('Tracking ${state.pathParameters['token']}'),
            ),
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
      await tester.tap(find.byKey(const Key('customer-scan-valid')));
      await tester.pumpAndSettle();

      expect(find.text('Tracking $testToken'), findsOneWidget);
    });
  });

  group('BB-CUST002 gallery upload', () {
    testWidgets('valid image shows confirmation and opens tracking',
        (tester) async {
      usePhoneSurface(tester);
      final image = _qrImage();
      final router = GoRouter(
        initialLocation: '/upload',
        routes: [
          GoRoute(
            path: '/upload',
            builder: (context, state) => UploadScreen(
              pickImage: () async => XFile(image.path),
              decodeToken: (path) async => testToken,
            ),
          ),
          GoRoute(
            path: '/track/:token',
            builder: (context, state) => Scaffold(
              body: Text('Tracking ${state.pathParameters['token']}'),
            ),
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

      await tester.tap(find.text('Choose an image'));
      await tester.pumpAndSettle();
      expect(find.text('QR code found'), findsOneWidget);

      await tester.tap(find.text('View my order'));
      await tester.pumpAndSettle();
      expect(find.text('Tracking $testToken'), findsOneWidget);
    });

    testWidgets('image without QR shows inline error', (tester) async {
      usePhoneSurface(tester);
      final image = _qrImage();
      await tester.pumpWidget(
        MaterialApp(
          theme: buildAppTheme(),
          home: UploadScreen(
            pickImage: () async => XFile(image.path),
            decodeToken: (path) async => null,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Choose an image'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No WashTag QR code found in that image. Try a clearer photo of the slip.',
        ),
        findsOneWidget,
      );
    });
  });
}
