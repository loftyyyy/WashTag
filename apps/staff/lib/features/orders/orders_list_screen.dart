import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/order.dart';
import '../../core/services/auth_provider.dart';
import '../../core/services/order_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';
import '../../core/widgets/status_confirmation.dart';

enum _OrderFilter { all, washing, ready, unpaid, overdue }

class OrdersListScreen extends StatefulWidget {
  const OrdersListScreen({super.key});

  @override
  State<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends State<OrdersListScreen> {
  _OrderFilter _filter = _OrderFilter.all;
  late Stream<List<WashOrder>> _ordersStream;
  bool _streamReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streamReady) return;
    _streamReady = true;
    _ordersStream = context.read<OrderService>().watchOrders();
  }

  void _retry() {
    setState(() {
      _ordersStream = context.read<OrderService>().watchOrders();
    });
  }

  List<WashOrder> _applyFilter(List<WashOrder> orders) => switch (_filter) {
    _OrderFilter.all => orders,
    _OrderFilter.washing =>
      orders.where((order) => order.status == OrderStatus.washing).toList(),
    _OrderFilter.ready =>
      orders.where((order) => order.status == OrderStatus.ready).toList(),
    _OrderFilter.unpaid =>
      orders
          .where((order) => order.paymentStatus == PaymentStatus.unpaid)
          .toList(),
    _OrderFilter.overdue =>
      orders.where((order) => order.isOverdue).toList(),
  };

  bool _isToday(DateTime? value) {
    if (value == null) return false;
    final now = DateTime.now();
    return value.year == now.year &&
        value.month == now.month &&
        value.day == now.day;
  }

  Future<void> _nextStep(WashOrder order) async {
    final next = order.status.next;
    if (next == null) return;
    if (!await confirmStatusChange(context, order: order, status: next)) return;
    if (!mounted) return;
    try {
      await context.read<OrderService>().updateStatus(
        orderId: order.id,
        newStatus: next,
        actor: context.read<AuthProvider>().user!,
      );
    } on OrderException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    return StaffScaffold(
      title: 'Orders',
      actions: [
        IconButton(
          tooltip: 'Daily summary',
          onPressed: () => context.push('/staff/summary'),
          style: AppButtonStyles.headerIcon(),
          icon: const Icon(AppIcons.barChart),
        ),
        if (isAdmin)
          AppHeaderActionButton(
            label: 'New order',
            icon: AppIcons.add,
            onPressed: () => context.push('/staff/new'),
          ),
      ],
      padded: false,
      child: StreamBuilder<List<WashOrder>>(
        stream: _ordersStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: 'Could not load orders. Check your connection.',
              onRetry: _retry,
            );
          }
          final orders = snapshot.data ?? const <WashOrder>[];
          final today = orders.where((order) => _isToday(order.createdAt));
          final loads = today.fold(0, (acc, order) => acc + order.loads);
          final cash = today
              .where((order) => order.paymentStatus == PaymentStatus.paid)
              .fold(0, (acc, order) => acc + order.total);
          final visible = _applyFilter(orders);

          return ListView.builder(
            padding: const EdgeInsets.all(24),
            itemCount: visible.isEmpty ? 1 : visible.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'Today',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 10),
                        const AppPill('Live', tone: AppPillTone.success),
                        const Spacer(),
                        SizedBox(
                          width: 44,
                          height: 44,
                          child: IconButton(
                            tooltip: 'Scan customer QR',
                            onPressed: () => context.push('/staff/scan'),
                            style: AppButtonStyles.headerIcon(scan: true),
                            icon: const Icon(AppIcons.qrScan, size: 24),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: StatCard(
                            label: 'Orders',
                            value: '${today.length}',
                            icon: AppIcons.receipt,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StatCard(
                            label: 'Loads',
                            value: '$loads',
                            icon: AppIcons.scale,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: StatCard(
                            label: 'Cash',
                            value: formatPeso(cash),
                            accent: true,
                            icon: AppIcons.payments,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final filter in _OrderFilter.values)
                          AppChoiceChip(
                            label: switch (filter) {
                              _OrderFilter.all => 'All',
                              _OrderFilter.washing => 'Washing',
                              _OrderFilter.ready => 'Ready',
                              _OrderFilter.unpaid => 'Unpaid',
                              _OrderFilter.overdue => 'Overdue',
                            },
                            selected: _filter == filter,
                            onSelected: (_) => setState(() => _filter = filter),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (visible.isEmpty)
                      EmptyView(
                        title: 'No orders here yet',
                        message: isAdmin
                            ? 'Tap New order to create the first one.'
                            : 'Create an order from the New order tab.',
                        icon: AppIcons.receipt,
                      ),
                  ],
                );
              }
              final order = visible[index - 1];
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _OrderCard(order: order, onNext: () => _nextStep(order)),
              );
            },
          );
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onNext});

  final WashOrder order;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final next = order.status.next;
    return AppCard(
      onTap: () => context.push('/staff/orders/${order.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '#${order.orderNumber}',
                      style: AppTypography.orderId(context),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        order.customerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AppPill(
                order.paymentStatus == PaymentStatus.paid ? 'Paid' : 'Unpaid',
                tone: order.paymentStatus == PaymentStatus.paid
                    ? AppPillTone.success
                    : AppPillTone.warning,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${formatWeight(order.weightKg)} kg · ${formatLoads(order.loads)}',
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${order.priceFinal ? '' : 'est. '}${formatPeso(order.priceFinal ? order.total : order.estimatedTotal)}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              OrderStatusPill(status: order.status),
              const Spacer(),
              if (next != null)
                SizedBox(
                  height: 40,
                  child: FilledButton(
                    onPressed: onNext,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 40),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    child: Text(
                      next == OrderStatus.claimed
                          ? 'Mark claimed'
                          : 'Start ${next.shortLabel.toLowerCase()}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                )
              else
                Text(
                  'Done',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
