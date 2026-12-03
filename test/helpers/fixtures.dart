import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:provider/single_child_widget.dart';
import 'package:washtag/app/theme.dart';
import 'package:washtag/core/models/app_user.dart';
import 'package:washtag/core/models/inventory.dart';
import 'package:washtag/core/models/shop_settings.dart';
import 'package:washtag/core/models/tracking_order.dart';
import 'package:washtag/core/services/auth_provider.dart';
import 'package:washtag/core/services/settings_service.dart';

const testToken = '0123456789abcdef0123456789abcdef';

class MockAuthProvider extends Mock implements AuthProvider {}

class MockSettingsProvider extends Mock implements SettingsProvider {}

AppUser testUser({bool admin = false}) => AppUser(
      name: admin ? 'Admin User' : 'Staff User',
      email: admin ? 'admin@washtag.app' : 'staff@washtag.app',
      role: admin ? UserRole.admin : UserRole.staff,
      active: true,
      id: admin ? 'admin@washtag.app' : 'staff@washtag.app',
    );

AuthProvider mockAuth({bool admin = false, bool signedIn = true}) {
  final mock = MockAuthProvider();
  when(() => mock.isAdmin).thenReturn(admin);
  when(() => mock.isSignedIn).thenReturn(signedIn);
  when(() => mock.user).thenReturn(signedIn ? testUser(admin: admin) : null);
  when(() => mock.initialized).thenReturn(true);
  when(() => mock.busy).thenReturn(false);
  when(() => mock.errorMessage).thenReturn(null);
  return mock;
}

SettingsProvider mockSettings([ShopSettings settings = ShopSettings.defaults]) {
  final mock = MockSettingsProvider();
  when(() => mock.settings).thenReturn(settings);
  when(() => mock.loading).thenReturn(false);
  when(() => mock.shop).thenReturn(settings);
  when(() => mock.error).thenReturn(null);
  return mock;
}

Map<String, dynamic> orderData({
  String token = testToken,
  int orderNumber = 1001,
  String customerName = 'Maria Santos',
  double weightKg = 4.5,
  int loads = 1,
  String status = 'received',
  bool priceFinal = false,
  bool paid = false,
  int estimatedTotal = 145,
  int total = 145,
  DateTime? createdAt,
}) =>
    {
      'orderNumber': orderNumber,
      'customerName': customerName,
      'customerPhone': '09171234521',
      'weightKg': weightKg,
      'loads': loads,
      'services': {'washDry': true, 'bleach': false, 'foldPack': false},
      'softener': const [],
      'washPrice': 135,
      'addOnsPrice': 0,
      'softenerPrice': 10,
      'estimatedTotal': estimatedTotal,
      'extraFees': const [],
      'total': total,
      'priceFinal': priceFinal,
      'paymentStatus': paid ? 'paid' : 'unpaid',
      'status': status,
      'estimatedReadyAt': Timestamp.fromDate(
        DateTime.now().add(const Duration(hours: 24)),
      ),
      'trackingToken': token,
      'createdBy': 'Admin',
      'createdAt': Timestamp.fromDate(createdAt ?? DateTime.now()),
      'updatedAt': Timestamp.fromDate(DateTime.now()),
      'claimedAt': status == 'claimed'
          ? Timestamp.fromDate(DateTime.now())
          : null,
    };

Map<String, dynamic> trackingData({
  String status = 'received',
  bool priceFinal = false,
  int total = 145,
}) =>
    {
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
}) =>
    TrackingOrder.fromMap(
      trackingData(status: status, priceFinal: priceFinal, total: total),
    );

Future<void> seedSettings(FakeFirebaseFirestore db) async {
  await db.doc('settings/shop').set(ShopSettings.defaults.toMap());
  await db.doc('public/shop').set({
    'shopName': 'WashTag Laundry',
    'shopPhone': '09171234567',
  });
}

Future<void> seedInventory(FakeFirebaseFirestore db) async {
  await db.doc('inventoryItems/detergent').set(
        const InventoryItem(
          id: 'detergent',
          name: 'Laundry detergent',
          category: InventoryCategory.detergent,
          quantity: 5000,
          reorderLevel: 1000,
          usagePerLoad: 100,
        ).toMap(),
      );
  await db.doc('inventoryItems/downy').set(
        const InventoryItem(
          id: 'downy',
          name: 'Downy',
          category: InventoryCategory.softener,
          quantity: 40,
          reorderLevel: 10,
          unitPrice: 10,
        ).toMap(),
      );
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

Future<void> pumpRouter(
  WidgetTester tester,
  Widget home, {
  List<SingleChildWidget> providers = const [],
}) async {
  usePhoneSurface(tester);
  final router = GoRouter(
    initialLocation: '/',
    routes: [GoRoute(path: '/', builder: (context, state) => home)],
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: providers,
      child: MaterialApp.router(
        theme: buildAppTheme(),
        routerConfig: router,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
