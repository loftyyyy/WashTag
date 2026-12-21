import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:washtag_customer/app/theme.dart';
import 'package:washtag_customer/core/models/tracking_order.dart';
import 'package:washtag_customer/core/services/tracking_service.dart';
import 'package:washtag_customer/features/tracking/tracking_screen.dart';

import '../helpers/fixtures.dart';

class MockTrackingService extends Mock implements TrackingService {}

void main() {
  late MockTrackingService service;
  late StreamController<TrackingOrder?> controller;

  setUp(() {
    service = MockTrackingService();
    controller = StreamController<TrackingOrder?>.broadcast();
    when(() => service.watch(testToken)).thenAnswer((_) => controller.stream);
  });

  tearDown(() async {
    await controller.close();
  });

  testWidgets('shows live status and final price, then cancels listener', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const TrackingScreen(token: testToken),
      providers: [Provider<TrackingService>.value(value: service)],
    );

    expect(find.text('Loading your order…'), findsOneWidget);
    expect(controller.hasListener, isTrue);

    controller.add(trackingOrder(status: 'washing'));
    await tester.pump();
    expect(find.text('Hi, Maria!'), findsOneWidget);
    expect(find.text('Washing'), findsWidgets);
    expect(find.text('Estimated total'), findsOneWidget);
    expect(find.text('₱145'), findsOneWidget);
    expect(find.text('Maria Santos'), findsNothing);
    expect(find.text('09171234521'), findsNothing);

    controller.add(
      trackingOrder(status: 'claimed', priceFinal: true, total: 175),
    );
    await tester.pump();
    expect(find.text('Final price'), findsOneWidget);
    expect(find.text('₱175'), findsOneWidget);
    expect(find.text('Cash at pickup'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(controller.hasListener, isFalse);
  });

  testWidgets('network errors offer a retry instead of not found', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const TrackingScreen(token: testToken),
      providers: [Provider<TrackingService>.value(value: service)],
    );
    controller.addError(
      FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text("Couldn't load your order"), findsOneWidget);
    expect(find.text('Order not found'), findsNothing);

    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.text('Loading your order…'), findsOneWidget);
    verify(() => service.watch(testToken)).called(2);
  });

  testWidgets('permission denied still reads as order not found', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const TrackingScreen(token: testToken),
      providers: [Provider<TrackingService>.value(value: service)],
    );
    controller.addError(
      FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Order not found'), findsWidgets);
    expect(find.text("Couldn't load your order"), findsNothing);
  });

  testWidgets('failed call shop launch shows a message', (tester) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => false);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );
    await pumpScreen(
      tester,
      const TrackingScreen(token: testToken),
      providers: [Provider<TrackingService>.value(value: service)],
    );
    controller.add(trackingOrder(status: 'ready'));
    await tester.pump();
    await tester.scrollUntilVisible(find.text('Call shop'), 300);
    await tester.tap(find.text('Call shop'));
    await tester.pumpAndSettle();
    expect(find.text('Could not open the dialer.'), findsOneWidget);
  });

  testWidgets('invalid token does not open tracking', (tester) async {
    final invalid = MockTrackingService();
    await pumpScreen(
      tester,
      const TrackingScreen(token: 'not-a-token'),
      providers: [Provider<TrackingService>.value(value: invalid)],
    );
    expect(find.text('Order not found'), findsWidgets);
    verifyNever(() => invalid.watch(any()));
  });

  for (final size in [const Size(390, 844), const Size(1280, 900)]) {
    testWidgets(
      'renders tracking at ${size.width.toInt()}px without overflow',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        await tester.pumpWidget(
          MaterialApp(
            theme: buildAppTheme(),
            home: MultiProvider(
              providers: [Provider<TrackingService>.value(value: service)],
              child: const TrackingScreen(token: testToken),
            ),
          ),
        );
        await tester.pump();
        controller.add(trackingOrder(status: 'ready'));
        await tester.pump();

        expect(find.text('Hi, Maria!'), findsOneWidget);
        expect(find.text('Order #1001'), findsOneWidget);
        expect(find.text('Current stage'), findsOneWidget);
        final orderIdText = tester.widget<Text>(find.text('Order #1001'));
        expect(orderIdText.style?.fontFamily, AppFonts.code);
        final greeting = tester.widget<Text>(find.text('Hi, Maria!'));
        expect(greeting.style?.fontFamily, AppFonts.metric);
        await tester.scrollUntilVisible(find.text('Call shop'), 300);
        expect(find.text('Call shop'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
