import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:washtag_customer/app/theme.dart';
import 'package:washtag_customer/core/models/tracking_order.dart';

const testToken = '0123456789abcdef0123456789abcdef';

Map<String, dynamic> trackingData({
  String status = 'received',
  bool priceFinal = false,
  int total = 145,
}) => {
  'orderNumber': 1001,
  'firstName': 'Maria',
  'maskedPhone': '09XX-XXX-**21',
  'shopName': 'WashTag Laundry',
  'shopPhone': '09171234567',
  'weightKg': 4.5,
  'loads': 1,
  'summary': 'Wash, dry, Downy x1',
  'status': status,
  'estimatedReadyAt': Timestamp.fromDate(
    DateTime.now().add(const Duration(hours: 24)),
  ),
  'estimatedTotal': 145,
  'total': total,
  'priceFinal': priceFinal,
  'paymentNote': 'cash_at_pickup',
  'updatedAt': Timestamp.fromDate(DateTime.now()),
  'expiresAt': null,
};

TrackingOrder trackingOrder({
  String status = 'received',
  bool priceFinal = false,
  int total = 145,
}) => TrackingOrder.fromMap(
  trackingData(status: status, priceFinal: priceFinal, total: total),
);

Future<void> seedPublicShop(FakeFirebaseFirestore db) async {
  await db.doc('public/shop').set({
    'shopName': 'WashTag Laundry',
    'shopPhone': '09171234567',
  });
}

Future<void> pumpScreen(
  WidgetTester tester,
  Widget home, {
  List<SingleChildWidget> providers = const [],
}) async {
  usePhoneSurface(tester);
  await tester.pumpWidget(
    MultiProvider(
      providers: providers,
      child: MaterialApp(theme: buildAppTheme(), home: home),
    ),
  );
  await tester.pump();
}

void usePhoneSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
