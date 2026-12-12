import 'package:cloud_firestore/cloud_firestore.dart';

class ExtraFeePreset {
  const ExtraFeePreset({
    required this.id,
    required this.label,
    required this.amount,
  });

  final String id;
  final String label;
  final int amount;

  factory ExtraFeePreset.fromMap(Map<String, dynamic> map) => ExtraFeePreset(
        id: map['id'] as String? ?? '',
        label: map['label'] as String? ?? '',
        amount: (map['amount'] as num?)?.round() ?? 0,
      );

  Map<String, dynamic> toMap() => {'id': id, 'label': label, 'amount': amount};

  ExtraFeePreset copyWith({String? label, int? amount}) => ExtraFeePreset(
        id: id,
        label: label ?? this.label,
        amount: amount ?? this.amount,
      );
}

class ShopSettings {
  const ShopSettings({
    this.shopName = 'WashTag Laundry',
    this.shopPhone = '',
    this.pricePerLoad = 135,
    this.maxKgPerLoad = 7,
    this.bleachPrice = 10,
    this.foldPackPrice = 15,
    this.defaultTurnaroundHours = 24,
    this.detergentMlPerLoad = 100,
    this.bleachMlPerLoad = 50,
    this.extraFeePresets = const [
      ExtraFeePreset(id: 'thick', label: 'Thick items drying fee', amount: 30),
      ExtraFeePreset(id: 'denim', label: 'Jeans / denim', amount: 15),
    ],
  });

  final String shopName;
  final String shopPhone;
  final int pricePerLoad;
  final int maxKgPerLoad;
  final int bleachPrice;
  final int foldPackPrice;
  final int defaultTurnaroundHours;
  final int detergentMlPerLoad;
  final int bleachMlPerLoad;
  final List<ExtraFeePreset> extraFeePresets;

  static const defaults = ShopSettings();

  factory ShopSettings.fromMap(Map<String, dynamic> map) => ShopSettings(
        shopName: map['shopName'] as String? ?? defaults.shopName,
        shopPhone: map['shopPhone'] as String? ?? '',
        pricePerLoad: (map['pricePerLoad'] as num?)?.round() ??
            defaults.pricePerLoad,
        maxKgPerLoad: (map['maxKgPerLoad'] as num?)?.round() ??
            defaults.maxKgPerLoad,
        bleachPrice:
            (map['bleachPrice'] as num?)?.round() ?? defaults.bleachPrice,
        foldPackPrice:
            (map['foldPackPrice'] as num?)?.round() ?? defaults.foldPackPrice,
        defaultTurnaroundHours:
            (map['defaultTurnaroundHours'] as num?)?.round() ??
                defaults.defaultTurnaroundHours,
        detergentMlPerLoad: (map['detergentMlPerLoad'] as num?)?.round() ??
            defaults.detergentMlPerLoad,
        bleachMlPerLoad: (map['bleachMlPerLoad'] as num?)?.round() ??
            defaults.bleachMlPerLoad,
        extraFeePresets: (map['extraFeePresets'] as List<dynamic>?)
                ?.whereType<Map<String, dynamic>>()
                .map(ExtraFeePreset.fromMap)
                .toList() ??
            defaults.extraFeePresets,
      );

  factory ShopSettings.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) =>
      ShopSettings.fromMap(doc.data() ?? const {});

  Map<String, dynamic> toMap() => {
        'shopName': shopName,
        'shopPhone': shopPhone,
        'pricePerLoad': pricePerLoad,
        'maxKgPerLoad': maxKgPerLoad,
        'bleachPrice': bleachPrice,
        'foldPackPrice': foldPackPrice,
        'defaultTurnaroundHours': defaultTurnaroundHours,
        'detergentMlPerLoad': detergentMlPerLoad,
        'bleachMlPerLoad': bleachMlPerLoad,
        'extraFeePresets':
            extraFeePresets.map((preset) => preset.toMap()).toList(),
      };

  ShopSettings copyWith({
    String? shopName,
    String? shopPhone,
    int? pricePerLoad,
    int? maxKgPerLoad,
    int? bleachPrice,
    int? foldPackPrice,
    int? defaultTurnaroundHours,
    int? detergentMlPerLoad,
    int? bleachMlPerLoad,
    List<ExtraFeePreset>? extraFeePresets,
  }) =>
      ShopSettings(
        shopName: shopName ?? this.shopName,
        shopPhone: shopPhone ?? this.shopPhone,
        pricePerLoad: pricePerLoad ?? this.pricePerLoad,
        maxKgPerLoad: maxKgPerLoad ?? this.maxKgPerLoad,
        bleachPrice: bleachPrice ?? this.bleachPrice,
        foldPackPrice: foldPackPrice ?? this.foldPackPrice,
        defaultTurnaroundHours:
            defaultTurnaroundHours ?? this.defaultTurnaroundHours,
        detergentMlPerLoad: detergentMlPerLoad ?? this.detergentMlPerLoad,
        bleachMlPerLoad: bleachMlPerLoad ?? this.bleachMlPerLoad,
        extraFeePresets: extraFeePresets ?? this.extraFeePresets,
      );
}
