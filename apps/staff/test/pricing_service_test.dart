import 'package:flutter_test/flutter_test.dart';
import 'package:washtag/core/models/order.dart';
import 'package:washtag/core/models/shop_settings.dart';
import 'package:washtag/core/services/pricing_service.dart';

void main() {
  group('weight to loads', () {
    final cases = <double, int>{
      0.1: 1,
      7.0: 1,
      7.1: 2,
      8.0: 2,
      14.0: 2,
      14.1: 3,
    };
    for (final entry in cases.entries) {
      test('${entry.key} kg is ${entry.value} load(s)', () {
        expect(
          PricingService.loadsFor(entry.key, 7),
          entry.value,
        );
      });
    }

    test('zero weight has no loads', () {
      expect(PricingService.loadsFor(0, 7), 0);
    });

    test('custom max kg per load is respected', () {
      expect(PricingService.loadsFor(10, 5), 2);
      expect(PricingService.loadsFor(10.1, 5), 3);
    });
  });

  group('pricing breakdown', () {
    test('4.5 kg with one Downy pack estimates 145', () {
      final breakdown = PricingService.breakdown(
        weightKg: 4.5,
        settings: ShopSettings.defaults,
        bleach: false,
        foldPack: false,
        softener: const [
          SoftenerLine(
            itemId: 'downy',
            brandName: 'Downy',
            qty: 1,
            unitPrice: 10,
          ),
        ],
      );
      expect(breakdown.loads, 1);
      expect(breakdown.washPrice, 135);
      expect(breakdown.addOnsPrice, 0);
      expect(breakdown.softenerPrice, 10);
      expect(breakdown.estimatedTotal, 145);
      expect(breakdown.total, 145);
    });

    test('add-ons are flat per order, not per load', () {
      final breakdown = PricingService.breakdown(
        weightKg: 15,
        settings: ShopSettings.defaults,
        bleach: true,
        foldPack: true,
        softener: const [],
      );
      expect(breakdown.loads, 3);
      expect(breakdown.washPrice, 405);
      expect(breakdown.addOnsPrice, 25);
      expect(breakdown.estimatedTotal, 430);
    });

    test('extra fees produce the final total', () {
      final breakdown = PricingService.breakdown(
        weightKg: 4.5,
        settings: ShopSettings.defaults,
        bleach: false,
        foldPack: false,
        softener: const [
          SoftenerLine(brandName: 'Downy', qty: 1, unitPrice: 10),
        ],
        extraFees: const [
          ExtraFee(label: 'Thick items drying fee', amount: 30),
        ],
      );
      expect(breakdown.estimatedTotal, 145);
      expect(breakdown.extraFeesTotal, 30);
      expect(breakdown.total, 175);
    });

    test('softener sums quantity times brand price', () {
      final total = PricingService.softenerPriceFor(const [
        SoftenerLine(brandName: 'Downy', qty: 2, unitPrice: 10),
        SoftenerLine(brandName: 'Surf', qty: 3, unitPrice: 8),
      ]);
      expect(total, 44);
    });

    test('summary lists services and softener', () {
      final summary = PricingService.summary(
        services: const OrderServices(bleach: true, foldPack: true),
        softener: const [
          SoftenerLine(brandName: 'Downy', qty: 1, unitPrice: 10),
        ],
      );
      expect(summary, 'Wash, dry, Bleach, Fold & pack, Downy x1');
    });
  });
}
