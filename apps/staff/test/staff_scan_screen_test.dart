import 'dart:async';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/models/order.dart';
import 'package:washtag/core/services/order_service.dart';
import 'package:washtag/features/orders/staff_scan_screen.dart';

const _token = 'abcdef0123456789abcdef0123456789';

class _ScannerButtons extends StatelessWidget {
  const _ScannerButtons({
    required this.onDetect,
    required this.onRetry,
    this.twice = false,
  });

  final ValueChanged<String> onDetect;
  final VoidCallback onRetry;
  final bool twice;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 100),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            key: const Key('scan-invalid'),
            onPressed: () => onDetect('not-a-qr'),
            child: const Text('invalid'),
          ),
          TextButton(
            key: const Key('scan-valid'),
            onPressed: () {
              onDetect('https://washtag.app/t/$_token');
              if (twice) onDetect('https://washtag.app/t/$_token');
            },
            child: const Text('valid'),
          ),
          TextButton(
            key: const Key('scan-unknown'),
            onPressed: () => onDetect(
              'https://washtag.app/t/ffffffffffffffffffffffffffffffff',
            ),
            child: const Text('unknown'),
          ),
        ],
      ),
    );
  }
}

class _DelayedOrderService extends OrderService {
  _DelayedOrderService(this.completer)
      : super(firestore: FakeFirebaseFirestore());

  final Completer<WashOrder?> completer;
  int calls = 0;

  @override
  Future<WashOrder?> findByTrackingToken(String token) {
    calls++;
    return completer.future;
  }
}

class _ThrowingOrderService extends OrderService {
  _ThrowingOrderService() : super(firestore: FakeFirebaseFirestore());

  @override
  Future<WashOrder?> findByTrackingToken(String token) async {
    throw Exception('network down');
  }
}

Widget _app({
  required OrderService service,
  required Widget Function(
    BuildContext,
    ValueChanged<String>,
    VoidCallback,
  ) builder,
  Future<BarcodeCapture?> Function(String path)? analyzeImage,
}) {
  final router = GoRouter(
    initialLocation: '/staff/scan',
    routes: [
      GoRoute(
        path: '/staff/scan',
        builder: (context, state) => StaffScanScreen(
          orderService: service,
          scannerBuilder: builder,
          analyzeImage: analyzeImage,
        ),
      ),
      GoRoute(
        path: '/staff/orders/:id',
        builder: (context, state) => Scaffold(
          body: Text('Order details ${state.pathParameters['id']}'),
        ),
      ),
      GoRoute(
        path: '/staff/orders',
        builder: (context, state) =>
            const Scaffold(body: Text('Orders list')),
      ),
    ],
  );
  return MaterialApp.router(theme: buildAppTheme(), routerConfig: router);
}

void main() {
  testWidgets('valid token opens order details and replaces the scanner',
      (tester) async {
    final db = FakeFirebaseFirestore();
    await db.collection('orders').doc('order-1').set({
      'orderNumber': 1001,
      'customerName': 'Maria Santos',
      'trackingToken': _token,
      'status': 'received',
    });
    final service = OrderService(firestore: db);

    await tester.pumpWidget(
      _app(
        service: service,
        builder: (context, onDetect, onRetry) =>
            _ScannerButtons(onDetect: onDetect, onRetry: onRetry),
      ),
    );
    await tester.tap(find.byKey(const Key('scan-valid')));
    await tester.pumpAndSettle();

    expect(find.text('Order details order-1'), findsOneWidget);
    expect(find.text('Scan QR'), findsNothing);
  });

  testWidgets('invalid QR shows message and resumes after delay',
      (tester) async {
    await tester.pumpWidget(
      _app(
        service: OrderService(firestore: FakeFirebaseFirestore()),
        builder: (context, onDetect, onRetry) =>
            _ScannerButtons(onDetect: onDetect, onRetry: onRetry),
      ),
    );
    await tester.tap(find.byKey(const Key('scan-invalid')));
    await tester.pump();

    expect(find.text("This isn't a WashTag QR code."), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    expect(find.text("This isn't a WashTag QR code."), findsNothing);
  });

  testWidgets('unknown token shows not-found and Scan again', (tester) async {
    await tester.pumpWidget(
      _app(
        service: OrderService(firestore: FakeFirebaseFirestore()),
        builder: (context, onDetect, onRetry) =>
            _ScannerButtons(onDetect: onDetect, onRetry: onRetry),
      ),
    );
    await tester.tap(find.byKey(const Key('scan-unknown')));
    await tester.pumpAndSettle();

    expect(find.text('No order found for this QR code.'), findsOneWidget);
    expect(find.text('Scan again'), findsOneWidget);
  });

  testWidgets('camera denied shows retry message', (tester) async {
    await tester.pumpWidget(
      _app(
        service: OrderService(firestore: FakeFirebaseFirestore()),
        builder: (context, onDetect, onRetry) =>
            StaffScannerCameraError(onRetry: onRetry),
      ),
    );

    expect(
      find.text('Camera access is needed to scan QR codes.'),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Upload QR code from gallery'), findsOneWidget);
  });

  testWidgets('lookup failure shows friendly retry', (tester) async {
    await tester.pumpWidget(
      _app(
        service: _ThrowingOrderService(),
        builder: (context, onDetect, onRetry) =>
            _ScannerButtons(onDetect: onDetect, onRetry: onRetry),
      ),
    );
    await tester.tap(find.byKey(const Key('scan-valid')));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Could not check this QR code. Check your connection and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('Scan again'), findsOneWidget);
  });

  testWidgets('second detection while processing is ignored', (tester) async {
    final completer = Completer<WashOrder?>();
    final service = _DelayedOrderService(completer);
    await tester.pumpWidget(
      _app(
        service: service,
        builder: (context, onDetect, onRetry) => _ScannerButtons(
          onDetect: onDetect,
          onRetry: onRetry,
          twice: true,
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('scan-valid')));
    await tester.pump();
    expect(service.calls, 1);

    completer.complete(null);
    await tester.pumpAndSettle();
    expect(service.calls, 1);
  });

  testWidgets('gallery decode failure shows read error, not invalid QR', (
    tester,
  ) async {
    const channel = MethodChannel('plugins.flutter.io/image_picker');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      return call.method == 'pickImage' ? 'missing.jpg' : null;
    });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    await tester.pumpWidget(
      _app(
        service: OrderService(firestore: FakeFirebaseFirestore()),
        analyzeImage: (path) async => throw Exception('decode failed'),
        builder: (context, onDetect, onRetry) =>
            _ScannerButtons(onDetect: onDetect, onRetry: onRetry),
      ),
    );
    await tester.tap(find.text('Upload QR code from gallery'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not read that image. Try another photo.'),
      findsOneWidget,
    );
    expect(find.text("This isn't a WashTag QR code."), findsNothing);
    expect(find.text('Scan again'), findsOneWidget);
  });

  testWidgets('gallery button paints a dark backdrop under its white label',
      (tester) async {
    await tester.pumpWidget(
      _app(
        service: OrderService(firestore: FakeFirebaseFirestore()),
        builder: (context, onDetect, onRetry) =>
            _ScannerButtons(onDetect: onDetect, onRetry: onRetry),
      ),
    );

    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Upload QR code from gallery'),
    );
    final background =
        button.style?.backgroundColor?.resolve(const <WidgetState>{});
    expect(background, isNotNull);
    expect(background!.computeLuminance(),
        lessThan(AppColors.surface.computeLuminance()));
  });
}
