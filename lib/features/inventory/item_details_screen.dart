import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/inventory.dart';
import '../../core/services/auth_provider.dart';
import '../../core/services/inventory_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';

class ItemDetailsScreen extends StatefulWidget {
  const ItemDetailsScreen({super.key, required this.itemId});

  final String itemId;

  @override
  State<ItemDetailsScreen> createState() => _ItemDetailsScreenState();
}

class _ItemDetailsScreenState extends State<ItemDetailsScreen> {
  Future<void> _adjust(InventoryItem item) async {
    final quantity = TextEditingController(
      text: item.quantity % 1 == 0
          ? item.quantity.round().toString()
          : item.quantity.toStringAsFixed(1),
    );
    final note = TextEditingController();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Adjust ${item.name}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: quantity,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: InputDecoration(
                labelText: 'New count (${item.unit})',
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: note,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                hintText: 'e.g. Physical count',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save count'),
          ),
        ],
      ),
    );
    if (saved != true || !mounted) {
      quantity.dispose();
      note.dispose();
      return;
    }
    final value = double.tryParse(quantity.text.trim());
    final noteText = note.text.trim();
    quantity.dispose();
    note.dispose();
    if (value == null || value < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid count.')),
      );
      return;
    }
    final actor = context.read<AuthProvider>().user;
    if (actor == null) return;
    try {
      await context.read<InventoryService>().adjust(
            itemId: item.id,
            newQuantity: value,
            note: noteText,
            actor: actor,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Count adjusted.')),
      );
    } on InventoryException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<InventoryItem?>(
      stream: context.read<InventoryService>().watchItem(widget.itemId),
      builder: (context, snapshot) {
        final item = snapshot.data;
        return StaffScaffold(
          title: item?.name ?? 'Item details',
          showBack: true,
          showNav: false,
          child: snapshot.connectionState == ConnectionState.waiting
              ? const LoadingView()
              : item == null
                  ? const ErrorView(message: 'Item not found.')
                  : _ItemBody(item: item, onAdjust: () => _adjust(item)),
        );
      },
    );
  }
}

class _ItemBody extends StatelessWidget {
  const _ItemBody({required this.item, required this.onAdjust});

  final InventoryItem item;
  final VoidCallback onAdjust;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      children: [
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.quantityLabel,
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (item.isLow)
                    const AppPill('Low stock', tone: AppPillTone.warning)
                  else
                    const AppPill('In stock', tone: AppPillTone.success),
                ],
              ),
              const SizedBox(height: 10),
              StockBar(fraction: item.stockFraction, low: item.isLow),
              const SizedBox(height: 16),
              KeyValueRow('Category', item.category.label),
              KeyValueRow('Reorder level', item.reorderLabel),
              if (item.isSoftener)
                KeyValueRow(
                  'Price per pack',
                  formatPeso(item.unitPrice ?? 0),
                )
              else
                KeyValueRow(
                  'Usage',
                  '${formatMl((item.usagePerLoad ?? 0).toDouble())} per load',
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppPrimaryButton(
          'Restock',
          icon: Icons.add_circle_outline,
          onPressed: () =>
              context.push('/staff/inventory/restock', extra: item.id),
        ),
        const SizedBox(height: 10),
        AppOutlinedButton(
          'Adjust count',
          icon: Icons.tune,
          onPressed: onAdjust,
        ),
        const SizedBox(height: 20),
        const SectionTitle('Stock history'),
        const SizedBox(height: 8),
        StreamBuilder<List<StockMovement>>(
          stream: context.read<InventoryService>().watchMovements(item.id),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingView();
            }
            final movements = snapshot.data ?? const <StockMovement>[];
            if (movements.isEmpty) {
              return Text(
                'No movements yet.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted),
              );
            }
            return AppCard(
              child: Column(
                children: [
                  for (var i = 0; i < movements.length; i++) ...[
                    _MovementRow(movement: movements[i], item: item),
                    if (i != movements.length - 1) const Divider(height: 20),
                  ],
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _MovementRow extends StatelessWidget {
  const _MovementRow({required this.movement, required this.item});

  final StockMovement movement;
  final InventoryItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final positive = movement.delta > 0;
    final amount = movement.delta.abs();
    final label = item.isSoftener
        ? '${amount.round()} pack${amount.round() == 1 ? '' : 's'}'
        : formatMl(amount);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                movement.reason.label,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w500),
              ),
              if (movement.note != null && movement.note!.isNotEmpty)
                Text(
                  movement.note!,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              Text(
                [
                  if (movement.at != null) formatDateTime(movement.at!),
                  if (movement.by != null && movement.by!.isNotEmpty)
                    movement.by!,
                ].join(' · '),
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: AppColors.muted),
              ),
            ],
          ),
        ),
        Text(
          '${positive ? '+' : '−'}$label',
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: positive ? AppColors.accentText : AppColors.warningText,
          ),
        ),
      ],
    );
  }
}
