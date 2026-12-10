import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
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
          return RefreshIndicator(
            onRefresh: () async => _reload(),
            child: ListView(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: 'Orders today',
                        value: '${data.orders}',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        label: 'Low stock',
                        value: '${data.lowStock.length}',
                        accent: data.lowStock.isNotEmpty,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: StatCard(
                        label: 'Cash collected',
                        value: formatPeso(data.cashCollected),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: StatCard(
                        label: 'Cash due',
                        value: formatPeso(data.cashDue),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const SectionTitle('Orders by status'),
                const SizedBox(height: 8),
                AppCard(
                  child: Column(
                    children: [
                      for (final status in OrderStatus.values)
                        KeyValueRow(
                          status.label,
                          '${data.statusCounts[status] ?? 0}',
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SectionTitle(
                  'Low stock',
                  action: TextButton(
                    onPressed: () => context.go('/staff/inventory'),
                    child: const Text('Inventory'),
                  ),
                ),
                const SizedBox(height: 8),
                AppCard(
                  child: data.lowStock.isEmpty
                      ? Text(
                          'All items are above their reorder level.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                        )
                      : Column(
                          children: [
                            for (final item in data.lowStock)
                              KeyValueRow(
                                item.name,
                                '${item.quantityLabel} left',
                              ),
                          ],
                        ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: AppPrimaryButton(
                        'Daily summary',
                        icon: Icons.bar_chart,
                        onPressed: () => context.push('/staff/summary'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: AppOutlinedButton(
                        'Settings',
                        icon: Icons.settings_outlined,
                        onPressed: () => context.push('/admin/settings'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                AppOutlinedButton(
                  'Inventory audit log',
                  icon: Icons.history,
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
