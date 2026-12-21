import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/models/app_user.dart';
import 'package:washtag/core/models/inventory.dart';
import 'package:washtag/core/models/order.dart';
import 'package:washtag/core/models/shop_settings.dart';
import 'package:washtag/core/services/order_service.dart';
import 'package:washtag/core/services/settings_service.dart';

import '../helpers/fixtures.dart';

const requirement = 'WB-ADM002 / BB-ADM003';

void main() {
  late FakeFirebaseFirestore db;
  late SettingsService settingsService;
  late OrderService orderService;

  setUp(() async {
    db = FakeFirebaseFirestore();
    settingsService = SettingsService(firestore: db);
    orderService = OrderService(firestore: db);
    await seedSettings(db);
    await db.doc('inventoryItems/detergent').set(
          const InventoryItem(
            id: 'detergent',
            name: 'Laundry detergent',
            category: InventoryCategory.detergent,
            quantity: 5000,
            reorderLevel: 1000,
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
    await db.collection('orders').doc('old').set(
          orderData(
            token: List.filled(32, 'a').join(),
            total: 145,
            estimatedTotal: 145,
          ),
        );
  });

  group('$requirement settings propagation', () {
    test('saved settings persist and drive new orders', () async {
      final updated = ShopSettings.defaults.copyWith(
        pricePerLoad: 150,
        detergentMlPerLoad: 200,
      );
      await settingsService.saveShop(updated);

      expect((await settingsService.getShop()).pricePerLoad, 150);
      final public = await db.doc('public/shop').get();
      expect(public.data()!['shopName'], updated.shopName);

      const actor = AppUser(
        name: 'Admin',
        email: 'admin@washtag.app',
        role: UserRole.admin,
        active: true,
      );
      final created = await orderService.createOrder(
        customerName: 'Maria Santos',
        customerPhone: '09171234521',
        weightKg: 4.5,
        bleach: false,
        foldPack: false,
        softener: const [
          SoftenerLine(itemId: 'downy', brandName: 'Downy', qty: 1, unitPrice: 10),
        ],
        estimatedReadyAt: DateTime.now().add(const Duration(hours: 24)),
        settings: updated,
        actor: actor,
      );
      expect(created.total, 160);

      final detergent = await db.doc('inventoryItems/detergent').get();
      expect(detergent.data()!['quantity'], 4800);
    });

    test('existing tracking docs get the new shop name and phone', () async {
      const token = 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
      await db.doc('tracking/$token').set({
        'orderNumber': 1001,
        'shopName': 'Old Shop',
        'shopPhone': '09170000000',
        'status': 'washing',
      });
      final updated = ShopSettings.defaults.copyWith(
        shopName: 'New Shop',
        shopPhone: '09171234567',
      );
      await settingsService.saveShop(updated);
      final tracking = await db.doc('tracking/$token').get();
      expect(tracking.data()!['shopName'], 'New Shop');
      expect(tracking.data()!['shopPhone'], '09171234567');
      expect(tracking.data()!['status'], 'washing');
    });

    test('historical order total is not mutated by settings changes',
        () async {
      await settingsService.saveShop(
        ShopSettings.defaults.copyWith(pricePerLoad: 200),
      );
      final old = await db.collection('orders').doc('old').get();
      expect(old.data()!['total'], 145);
      expect(old.data()!['estimatedTotal'], 145);
    });
  });
}
