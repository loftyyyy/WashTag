import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/inventory.dart';
import '../../core/models/order.dart';
import '../../core/services/report_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  Future<DashboardData>? _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future ??= context.read<ReportService>().loadDashboard();
  }

  void _reload() {
    setState(() {
      _future = context.read<ReportService>().loadDashboard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StaffScaffold(
      title: 'Dashboard',
      appBarColor: AppColors.surface,
      headerDivider: true,
      padded: false,
      child: FutureBuilder<DashboardData>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return ErrorView(
              message: 'Could not load the dashboard.',
              onRetry: _reload,
            );
          }
          final data = snapshot.data!;
          final activeStatuses = data.statusCounts.values
              .where((count) => count > 0)
              .length;
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _KpiCard(
                          label: 'Orders today',
                          value: '${data.orders}',
                          icon: Icons.receipt_long_outlined,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _KpiCard(
                          label: 'Low stock',
                          value: '${data.lowStock.length}',
                          icon: Icons.inventory_2_outlined,
                          iconColor: data.lowStock.isEmpty
                              ? AppColors.muted
                              : AppColors.lowStock,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _KpiCard(
                          label: 'Cash collected',
                          value: formatPeso(data.cashCollected),
                          icon: Icons.payments_outlined,
                          background: AppColors.accentSoft,
                          iconColor: AppColors.accentText,
                          valueColor: AppColors.accentText,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _KpiCard(
                          label: 'Cash due',
                          value: formatPeso(data.cashDue),
                          icon: Icons.receipt_long_outlined,
                          background: AppColors.warningSurface,
                          iconColor: AppColors.warningText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SectionTitle(
                  'Orders by status',
                  action: Text(
                    '$activeStatuses active',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                _DashboardCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [
                      for (final status in OrderStatus.values)
                        _StatusRow(
                          status: status,
                          count: data.statusCounts[status] ?? 0,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SectionTitle(
                  'Low stock',
                  action: TextButton(
                    onPressed: () => context.go('/staff/inventory'),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      textStyle: theme.textTheme.labelMedium,
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Inventory'),
                        SizedBox(width: 2),
                        Icon(Icons.chevron_right, size: 17),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                _DashboardCard(
                  padding: const EdgeInsets.all(16),
                  child: data.lowStock.isEmpty
                      ? const _AllStockOk()
                      : Column(
                          children: [
                            for (var i = 0; i < data.lowStock.length; i++) ...[
                              _LowStockRow(item: data.lowStock[i]),
                              if (i != data.lowStock.length - 1)
                                const Divider(height: 20),
                            ],
                          ],
                        ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: _ActionButton(
                        label: 'Daily summary',
                        icon: Icons.bar_chart_rounded,
                        filled: true,
                        onPressed: () => context.push('/staff/summary'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ActionButton(
                        label: 'Settings',
                        icon: Icons.settings_outlined,
                        onPressed: () => context.push('/admin/settings'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _ActionButton(
                  label: 'Inventory audit log',
                  icon: Icons.history_rounded,
                  onPressed: () => context.push('/admin/inventory-audit'),
                ),
                const SizedBox(height: 12),
                Text(
                  'Create a new order from the Orders screen.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  const _DashboardCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.background = AppColors.surface,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F2A2E),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    this.background = AppColors.surface,
    this.iconColor = AppColors.muted,
    this.valueColor = AppColors.ink,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color background;
  final Color iconColor;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _DashboardCard(
      padding: const EdgeInsets.all(14),
      background: background,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontFamily: AppFonts.card,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppColors.ink,
                  ),
                ),
              ),
              Icon(icon, size: 18, color: iconColor),
            ],
          ),
          const SizedBox(height: 16),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: theme.textTheme.titleLarge?.copyWith(
                fontFamily: AppFonts.metric,
                fontSize: 32,
                fontWeight: FontWeight.w700,
                color: valueColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.status, required this.count});

  final OrderStatus status;
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = count > 0;
    final dotColor = active ? const Color(0xFF1E8B5A) : AppColors.inputBorder;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              status.label,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: AppFonts.card,
                fontSize: 15,
                color: active ? AppColors.ink : AppColors.muted,
                fontWeight: active ? FontWeight.w500 : FontWeight.w400,
              ),
            ),
          ),
          SizedBox(
            width: 44,
            child: Center(
              child: active
                  ? Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F4EC),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$count',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontFamily: AppFonts.metric,
                          color: const Color(0xFF1E6B43),
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    )
                  : Text(
                      '0',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontFamily: AppFonts.metric,
                        fontWeight: FontWeight.w700,
                        color: AppColors.muted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AllStockOk extends StatelessWidget {
  const _AllStockOk();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(
            color: Color(0xFFE6F4EC),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 18,
            color: Color(0xFF1E6B43),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'All items are above their reorder level.',
            style: theme.textTheme.bodySmall?.copyWith(
              fontFamily: AppFonts.card,
              fontSize: 14,
              color: AppColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

class _LowStockRow extends StatelessWidget {
  const _LowStockRow({required this.item});

  final InventoryItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        const Icon(
          Icons.warning_amber_rounded,
          size: 18,
          color: AppColors.lowStock,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            item.name,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFamily: AppFonts.card,
              fontSize: 15,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Text(
          '${item.quantityLabel} left',
          style: theme.textTheme.bodySmall?.copyWith(
            fontFamily: AppFonts.metric,
            color: AppColors.warningText,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.filled = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textStyle = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w600,
    );
    final padding = const EdgeInsets.symmetric(horizontal: 10);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 18),
        const SizedBox(width: 7),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );
    return SizedBox(
      width: double.infinity,
      height: 46,
      child: filled
          ? FilledButton(
              onPressed: onPressed,
              style: FilledButton.styleFrom(
                padding: padding,
                shape: shape,
                textStyle: textStyle,
              ),
              child: child,
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                padding: padding,
                shape: shape,
                textStyle: textStyle,
              ),
              child: child,
            ),
    );
  }
}
