import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:washtag/core/models/tracking_order.dart';
import 'package:washtag/core/services/order_service.dart';
import 'package:washtag/features/customer/tracking_screen.dart';

import '../helpers/fixtures.dart';

class MockTrackingService extends Mock implements TrackingService {}

void main() {
  group('WB-CUST002 / BB-CUST004 live tracking and rebuild scope', () {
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

    testWidgets('shows live status and final price, then cancels listener',
        (tester) async {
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
  });

  group('BB-CUST003 invalid token shows not found', () {
    testWidgets('invalid token does not open tracking', (tester) async {
      final service = MockTrackingService();
      await pumpScreen(
        tester,
        const TrackingScreen(token: 'not-a-token'),
        providers: [Provider<TrackingService>.value(value: service)],
      );
      expect(find.text('Order not found'), findsWidgets);
      verifyNever(() => service.watch(any()));
    });
  });
}
