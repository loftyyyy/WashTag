import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/inventory.dart';
import '../../core/services/inventory_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';

class InventoryAuditScreen extends StatefulWidget {
  const InventoryAuditScreen({super.key});

  @override
  State<InventoryAuditScreen> createState() => _InventoryAuditScreenState();
}

class _InventoryAuditScreenState extends State<InventoryAuditScreen> {
  Future<List<InventoryAuditEntry>>? _future;
  StockReason? _filter;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= context.read<InventoryService>().loadAuditLog();
  }

  void _reload() {
    setState(() {
      _future = context.read<InventoryService>().loadAuditLog();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StaffScaffold(
      title: 'Inventory audit',
      showBack: true,
      showNav: false,
      actions: [
        IconButton(
          tooltip: 'Refresh audit log',
          onPressed: _reload,
          icon: const Icon(AppIcons.refresh),
        ),
        const SizedBox(width: 8),
      ],
      child: FutureBuilder<List<InventoryAuditEntry>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: 'Could not load the inventory audit log.',
              onRetry: _reload,
            );
          }
          final entries = snapshot.data ?? const <InventoryAuditEntry>[];
          final visible = _filter == null
              ? entries
              : entries
                    .where((entry) => entry.movement.reason == _filter)
                    .toList(growable: false);
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              itemCount: visible.isEmpty ? 2 : visible.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'STOCK CONTROL',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: AppColors.accentText,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Inventory change log',
                          style: theme.textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Every deduction, restock and count adjustment, '
                          'with the staff member who made it.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final reason in <StockReason?>[
                              null,
                              ...StockReason.values,
                            ])
                              ChoiceChip(
                                label: Text(reason?.label ?? 'All'),
                                selected: _filter == reason,
                                showCheckmark: false,
                                onSelected: (_) =>
                                    setState(() => _filter = reason),
                                labelStyle: TextStyle(
                                  color: _filter == reason
                                      ? AppColors.accentText
                                      : AppColors.muted,
                                  fontWeight: _filter == reason
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  );
                }
                if (visible.isEmpty) {
                  return EmptyView(
                    title: _filter == null
                        ? 'No changes recorded yet'
                        : 'No matching changes',
                    message: _filter == null
                        ? 'Restocks, count adjustments and order deductions '
                              'will appear here.'
                        : 'No ${_filter!.label.toLowerCase()} records found.',
                    icon: AppIcons.history,
                  );
                }
                final entry = visible[index - 1];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _AuditCard(entry: entry),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _AuditCard extends StatelessWidget {
  const _AuditCard({required this.entry});

  final InventoryAuditEntry entry;

  String get _deltaLabel {
    final amount = entry.movement.delta.abs();
    final label = entry.item.isSoftener
        ? '${amount.round()} pack${amount.round() == 1 ? '' : 's'}'
        : formatMl(amount);
    return '${entry.movement.delta >= 0 ? '+' : '−'}$label';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final movement = entry.movement;
    final positive = movement.delta >= 0;
    final tone = switch (movement.reason) {
      StockReason.restock => AppPillTone.success,
      StockReason.order => AppPillTone.accent,
      StockReason.adjustment => AppPillTone.warning,
    };
    final actor = movement.by?.trim();
    final actorDetail = [
      if (movement.byEmail != null && movement.byEmail!.isNotEmpty)
        movement.byEmail!,
      if (movement.byRole != null && movement.byRole!.isNotEmpty)
        movement.byRole![0].toUpperCase() + movement.byRole!.substring(1),
    ].join(' · ');
    final timestamp = movement.at;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.item.name,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        AppPill(movement.reason.label, tone: tone),
                        if (entry.item.isLow) ...[
                          const SizedBox(width: 6),
                          const AppPill('Low stock', tone: AppPillTone.warning),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _deltaLabel,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: positive
                      ? AppColors.accentText
                      : AppColors.warningText,
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                AppIcons.person,
                size: 16,
                color: AppColors.muted,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      actor == null || actor.isEmpty ? 'Unknown staff' : actor,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (actorDetail.isNotEmpty)
                      Text(
                        actorDetail,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                timestamp == null
                    ? 'No timestamp'
                    : '${formatFullDate(timestamp)} · '
                          '${formatTime(timestamp)}',
                textAlign: TextAlign.right,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
          if (movement.note != null && movement.note!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              movement.note!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: AppColors.muted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
