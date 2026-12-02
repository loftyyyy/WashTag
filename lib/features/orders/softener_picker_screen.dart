import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/inventory.dart';
import '../../core/models/order.dart';
import '../../core/services/inventory_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';

class SoftenerPickerScreen extends StatefulWidget {
  const SoftenerPickerScreen({super.key});

  @override
  State<SoftenerPickerScreen> createState() => _SoftenerPickerScreenState();
}

class _SoftenerPickerScreenState extends State<SoftenerPickerScreen> {
  final Map<String, int> _quantities = {};
  final _otherName = TextEditingController();
  final _otherPrice = TextEditingController();
  late Stream<List<InventoryItem>> _itemsStream;
  int _otherQty = 0;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _itemsStream = context.read<InventoryService>().watchItems();
    final extra = GoRouterState.of(context).extra;
    if (extra is List<SoftenerLine>) {
      for (final line in extra) {
        if (line.itemId != null) {
          _quantities[line.itemId!] = line.qty;
        } else {
          _otherName.text = line.brandName;
          _otherPrice.text = '${line.unitPrice}';
          _otherQty = line.qty;
        }
      }
    }
  }

  @override
  void dispose() {
    _otherName.dispose();
    _otherPrice.dispose();
    super.dispose();
  }

  List<SoftenerLine> _buildSelection(List<InventoryItem> items) {
    final lines = <SoftenerLine>[];
    for (final item in items) {
      final qty = _quantities[item.id] ?? 0;
      if (qty <= 0) continue;
      lines.add(
        SoftenerLine(
          itemId: item.id,
          brandName: item.name,
          qty: qty,
          unitPrice: item.unitPrice ?? 0,
        ),
      );
    }
    if (_otherQty > 0) {
      final price = int.tryParse(_otherPrice.text.trim()) ?? 0;
      if (_otherName.text.trim().isEmpty) {
        throw const FormatException('Enter the other brand name.');
      }
      if (price <= 0) {
        throw const FormatException('Enter the other brand price per pack.');
      }
      lines.add(
        SoftenerLine(
          brandName: _otherName.text.trim(),
          qty: _otherQty,
          unitPrice: price,
        ),
      );
    }
    return lines;
  }

  void _add(List<InventoryItem> items) {
    try {
      final lines = _buildSelection(items);
      if (lines.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Choose at least one pack.')),
        );
        return;
      }
      context.pop(lines);
    } on FormatException catch (error) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Choose fabric softener')),
      body: SafeArea(
        child: StreamBuilder<List<InventoryItem>>(
          stream: _itemsStream,
          builder: (context, snapshot) {
            final items = (snapshot.data ?? const <InventoryItem>[])
                .where((item) => item.category == InventoryCategory.softener)
                .toList(growable: false);
            final lines = _buildSelectionSafe(items);
            final total = lines.fold(0, (acc, line) => acc + line.total);
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  'Softener is charged per pack. Each selected brand is '
                  'deducted from its inventory.',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(height: 16),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const LoadingView()
                else if (items.isEmpty)
                  const EmptyView(
                    title: 'No softener brands yet',
                    message:
                        'An admin can add brands in Settings. You can still use Other brand.',
                    icon: Icons.inventory_2_outlined,
                  )
                else
                  for (final item in items) ...[
                    _SoftenerRow(
                      item: item,
                      quantity: _quantities[item.id] ?? 0,
                      onChanged: (value) =>
                          setState(() => _quantities[item.id] = value),
                    ),
                    const SizedBox(height: 10),
                  ],
                const SizedBox(height: 8),
                const SectionTitle('Other brand'),
                const SizedBox(height: 8),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _otherName,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Brand name',
                          hintText: 'e.g. Champion',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: _otherPrice,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Price per pack',
                          prefixText: '₱ ',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Quantity',
                              style: theme.textTheme.bodyMedium
                                  ?.copyWith(color: AppColors.muted),
                            ),
                          ),
                          QuantityStepper(
                            value: _otherQty.toDouble(),
                            min: 0,
                            max: 99,
                            label: 'packs',
                            onChanged: (value) =>
                                setState(() => _otherQty = value.round()),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AppCard(
                  color: AppColors.accentSoft,
                  child: Column(
                    children: [
                      KeyValueRow(
                        'Selected',
                        lines.isEmpty
                            ? 'None'
                            : lines
                                .map((line) =>
                                    '${line.brandName} x${line.qty}')
                                .join(', '),
                      ),
                      KeyValueRow(
                        'Softener total',
                        formatPeso(total),
                        bold: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AppPrimaryButton(
                  'Add to order',
                  onPressed: () => _add(items),
                  icon: Icons.check,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  List<SoftenerLine> _buildSelectionSafe(List<InventoryItem> items) {
    try {
      return _buildSelection(items);
    } on FormatException {
      return const [];
    }
  }
}

class _SoftenerRow extends StatelessWidget {
  const _SoftenerRow({
    required this.item,
    required this.quantity,
    required this.onChanged,
  });

  final InventoryItem item;
  final int quantity;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        item.name,
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(fontWeight: FontWeight.w500),
                      ),
                    ),
                    if (item.isLow) ...[
                      const SizedBox(width: 8),
                      const AppPill('Low stock', tone: AppPillTone.warning),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${formatPeso(item.unitPrice ?? 0)} per pack · ${item.quantityLabel} left',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          QuantityStepper(
            value: quantity.toDouble(),
            min: 0,
            max: 99,
            onChanged: (value) => onChanged(value.round()),
          ),
        ],
      ),
    );
  }
}
