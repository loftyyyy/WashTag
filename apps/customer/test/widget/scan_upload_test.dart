import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:washtag_customer/app/theme.dart';
import 'package:washtag_customer/features/scan/scan_screen.dart';
import 'package:washtag_customer/features/tracking/not_found_screen.dart';
import 'package:washtag_customer/features/upload/upload_screen.dart';

import '../helpers/fixtures.dart';

File _qrImage() => File('assets/logo/Logo@1x.png');

void main() {
  testWidgets('scan gallery button stays visible over camera preview', (
    tester,
  ) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: ScanScreen(
          scannerBuilder: (context, onDetect) => const SizedBox.expand(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = tester.widget<OutlinedButton>(
      find.ancestor(
        of: find.text('Upload from gallery'),
        matching: find.byType(OutlinedButton),
      ),
    );
    expect(
      button.style?.backgroundColor?.resolve(const {}),
      Colors.black.withValues(alpha: 0.45),
    );
    expect(button.style?.foregroundColor?.resolve(const {}), Colors.white);
  });

  testWidgets('invalid QR opens order not found instead of alert', (
    tester,
  ) async {
    usePhoneSurface(tester);
    final router = GoRouter(
      initialLocation: '/scan',
      routes: [
        GoRoute(
          path: '/scan',
          builder: (context, state) => ScanScreen(
            scannerBuilder: (context, onDetect) => Center(
              child: TextButton(
                key: const Key('scan-invalid'),
                onPressed: () {
                  onDetect('https://example.com/not-a-washtag-qr');
                  onDetect('https://example.com/not-a-washtag-qr');
                },
                child: const Text('scan invalid'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/not-found',
          builder: (context, state) => const NotFoundScreen(),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scan-invalid')));
    await tester.pumpAndSettle();

    expect(find.text('Order not found'), findsWidgets);
    expect(find.text('That is not a WashTag QR code.'), findsNothing);
    expect(find.text('Scan again'), findsOneWidget);
    expect(find.text('Upload another image'), findsOneWidget);
  });

  testWidgets('valid scan opens tracking without auth', (tester) async {
    usePhoneSurface(tester);
    final router = GoRouter(
      initialLocation: '/scan',
      routes: [
        GoRoute(
          path: '/scan',
          builder: (context, state) => ScanScreen(
            scannerBuilder: (context, onDetect) => Center(
              child: TextButton(
                key: const Key('scan-valid'),
                onPressed: () => onDetect('https://washtag.app/t/$testToken'),
                child: const Text('scan'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/track/:token',
          builder: (context, state) =>
              Scaffold(body: Text('Tracking ${state.pathParameters['token']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('scan-valid')));
    await tester.pumpAndSettle();

    expect(find.text('Tracking $testToken'), findsOneWidget);
  });

  testWidgets('valid image shows confirmation and opens tracking', (
    tester,
  ) async {
    usePhoneSurface(tester);
    final bytes = (await tester.runAsync(() => _qrImage().readAsBytes()))!;
    final router = GoRouter(
      initialLocation: '/upload',
      routes: [
        GoRoute(
          path: '/upload',
          builder: (context, state) => UploadScreen(
            pickImage: () async => XFile.fromData(bytes, name: 'slip.png'),
            decodeToken: (path) async => testToken,
          ),
        ),
        GoRoute(
          path: '/track/:token',
          builder: (context, state) =>
              Scaffold(body: Text('Tracking ${state.pathParameters['token']}')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(theme: buildAppTheme(), routerConfig: router),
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
    final bytes = (await tester.runAsync(() => _qrImage().readAsBytes()))!;
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(),
        home: UploadScreen(
          pickImage: () async => XFile.fromData(bytes, name: 'slip.png'),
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
}
