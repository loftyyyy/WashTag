import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/inventory.dart';
import '../../core/services/auth_provider.dart';
import '../../core/services/inventory_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';

class InventoryListScreen extends StatelessWidget {
  const InventoryListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    return StaffScaffold(
      title: 'Inventory',
      actions: [
        if (isAdmin)
          IconButton(
            tooltip: 'Inventory audit log',
            onPressed: () => context.push('/admin/inventory-audit'),
            style: AppButtonStyles.headerIcon(),
            icon: const Icon(AppIcons.history),
          ),
        AppHeaderActionButton(
          label: 'Restock',
          icon: AppIcons.add,
          onPressed: () => context.push('/staff/inventory/restock'),
        ),
      ],
      padded: false,
      child: StreamBuilder<List<InventoryItem>>(
        stream: context.read<InventoryService>().watchItems(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return const ErrorView(
              message: 'Could not load inventory. Check your connection.',
            );
          }
          final items = snapshot.data ?? const <InventoryItem>[];
          if (items.isEmpty) {
            return EmptyView(
              title: 'No inventory items',
              message: 'Add stock so orders can deduct supplies.',
              icon: AppIcons.inventory,
              action: AppPrimaryButton(
                'Restock',
                onPressed: () => context.push('/staff/inventory/restock'),
              ),
            );
          }
          final groups = <InventoryCategory, List<InventoryItem>>{};
          for (final item in items) {
            groups.putIfAbsent(item.category, () => []).add(item);
          }
          return ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const AppPill(
                'Low stock items are flagged',
                tone: AppPillTone.warning,
              ),
              const SizedBox(height: 16),
              for (final category in InventoryCategory.values)
                if (groups[category]?.isNotEmpty ?? false) ...[
                  SectionTitle(category.label),
                  const SizedBox(height: 8),
                  for (final item in groups[category]!)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _InventoryRow(item: item),
                    ),
                  const SizedBox(height: 12),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _InventoryRow extends StatelessWidget {
  const _InventoryRow({required this.item});

  final InventoryItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: () => item.isLow
          ? context.push('/staff/inventory/restock', extra: item.id)
          : context.push('/staff/inventory/${item.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (item.isLow) ...[
                const AppPill('Low stock', tone: AppPillTone.warning),
                IconButton(
                  tooltip: 'View ${item.name} details',
                  onPressed: () =>
                      context.push('/staff/inventory/${item.id}'),
                  icon: const Icon(AppIcons.chevronRight, size: 20),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                item.quantityLabel,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (item.isSoftener && item.unitPrice != null) ...[
                Text(
                  '· ${formatPeso(item.unitPrice!)}/pack',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ],
              const Spacer(),
              Text(
                'Reorder at ${item.reorderLabel}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          StockBar(fraction: item.stockFraction, low: item.isLow),
        ],
      ),
    );
  }
}
