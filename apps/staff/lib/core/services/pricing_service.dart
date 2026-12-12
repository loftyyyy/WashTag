import '../models/order.dart';
import '../models/shop_settings.dart';

class PriceBreakdown {
  const PriceBreakdown({
    required this.loads,
    required this.washPrice,
    required this.addOnsPrice,
    required this.softenerPrice,
    required this.estimatedTotal,
    required this.extraFeesTotal,
    required this.total,
  });

  final int loads;
  final int washPrice;
  final int addOnsPrice;
  final int softenerPrice;
  final int estimatedTotal;
  final int extraFeesTotal;
  final int total;
}

/// Pure pricing rules from section 4 of the specification.
class PricingService {
  const PricingService();

  static int loadsFor(double weightKg, int maxKgPerLoad) {
    if (weightKg <= 0) return 0;
    if (maxKgPerLoad <= 0) return 1;
    return (weightKg / maxKgPerLoad).ceil();
  }

  static int washPriceFor(int loads, int pricePerLoad) =>
      loads * pricePerLoad;

  static int addOnsPriceFor({
    required int bleachPrice,
    required int foldPackPrice,
    required bool bleach,
    required bool foldPack,
  }) =>
      (bleach ? bleachPrice : 0) + (foldPack ? foldPackPrice : 0);

  static int softenerPriceFor(List<SoftenerLine> lines) =>
      lines.fold(0, (acc, line) => acc + line.total);

  static PriceBreakdown breakdown({
    required double weightKg,
    required ShopSettings settings,
    required bool bleach,
    required bool foldPack,
    required List<SoftenerLine> softener,
    List<ExtraFee> extraFees = const [],
  }) {
    final loads = loadsFor(weightKg, settings.maxKgPerLoad);
    final washPrice = washPriceFor(loads, settings.pricePerLoad);
    final addOns = addOnsPriceFor(
      bleachPrice: settings.bleachPrice,
      foldPackPrice: settings.foldPackPrice,
      bleach: bleach,
      foldPack: foldPack,
    );
    final softenerPrice = softenerPriceFor(softener);
    final estimated = washPrice + addOns + softenerPrice;
    final fees = extraFees.fold(0, (acc, fee) => acc + fee.amount);
    return PriceBreakdown(
      loads: loads,
      washPrice: washPrice,
      addOnsPrice: addOns,
      softenerPrice: softenerPrice,
      estimatedTotal: estimated,
      extraFeesTotal: fees,
      total: estimated + fees,
    );
  }

  /// e.g. "Wash, dry, Downy x1"
  static String summary({
    required OrderServices services,
    required List<SoftenerLine> softener,
  }) {
    final parts = <String>[];
    if (services.washDry) parts.add('Wash, dry');
    if (services.bleach) parts.add('Bleach');
    if (services.foldPack) parts.add('Fold & pack');
    for (final line in softener) {
      parts.add('${line.brandName} x${line.qty}');
    }
    return parts.join(', ');
  }
}
