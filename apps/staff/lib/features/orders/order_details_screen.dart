import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../core/models/order.dart';
import '../../core/services/auth_provider.dart';
import '../../core/services/order_service.dart';
import '../../core/utils/date_validation.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';
import '../../core/widgets/status_confirmation.dart';

class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  bool _busy = false;
  late final Stream<WashOrder?> _orderStream;
  late final Stream<List<StatusHistoryEntry>> _historyStream;
  bool _streamsReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streamsReady) return;
    _streamsReady = true;
    final service = context.read<OrderService>();
    _orderStream = service.watchOrder(widget.orderId);
    _historyStream = service.watchHistory(widget.orderId);
  }

  Future<void> _run(Future<void> Function() action, {String? success}) async {
    setState(() => _busy = true);
    try {
      await action();
      if (!mounted) return;
      if (success != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
      }
    } on OrderException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update the order.')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _setStatus(WashOrder order, OrderStatus status) async {
    if (order.status == status || _busy) return;
    if (!await confirmStatusChange(context, order: order, status: status)) {
      return;
    }
    if (!mounted) return;
    await _run(
      () => context.read<OrderService>().updateStatus(
        orderId: order.id,
        newStatus: status,
        actor: context.read<AuthProvider>().user!,
      ),
      success: 'Order moved to ${status.shortLabel.toLowerCase()}.',
    );
  }

  Future<void> _finalize(WashOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Finalize the price?'),
        content: const Text(
          'The total will be locked. Staff cannot add or edit fees after this.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Finalize price'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _run(
      () => context.read<OrderService>().finalizePrice(order.id),
      success: 'Price finalized.',
    );
  }

  Future<void> _markPaid(WashOrder order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Record cash payment?'),
        content: Text(
          '${formatPeso(order.total)} in cash from ${order.customerName}. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Mark as paid'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(
      () => context.read<OrderService>().markPaid(order.id),
      success: 'Payment recorded as cash.',
    );
  }

  Future<void> _callCustomer(WashOrder order) async {
    final phone = order.customerPhone.replaceAll(RegExp(r'\s'), '');
    if (phone.isEmpty) return;
    var launched = false;
    try {
      launched = await launchUrl(Uri(scheme: 'tel', path: phone));
    } catch (_) {
      // Fall through to the message below.
    }
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the dialer.')),
      );
    }
  }

  Future<void> _editReadyAt(WashOrder order) async {
    final now = DateTime.now();
    final current = order.estimatedReadyAt ?? now.add(const Duration(hours: 1));
    final initial = current.isBefore(now)
        ? now.add(const Duration(hours: 1))
        : current;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    final readyAt = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (isPastPickup(readyAt)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pickup time must be in the future.')),
      );
      return;
    }
    await _run(
      () => context.read<OrderService>().updateEstimatedReadyAt(
        orderId: order.id,
        estimatedReadyAt: readyAt,
      ),
      success: 'Pickup estimate updated.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<WashOrder?>(
      stream: _orderStream,
      builder: (context, snapshot) {
        final order = snapshot.data;
        final title = order == null
            ? 'Order details'
            : 'Order #${order.orderNumber}';
        return StaffScaffold(
          title: title,
          titleWidget: order == null
              ? null
              : Text(title, style: AppTypography.orderId(context, size: 20)),
          showBack: true,
          showNav: false,
          actions: [
            if (order != null)
              IconButton(
                tooltip: 'Show QR slip',
                onPressed: () => context.push('/staff/orders/${order.id}/slip'),
                style: AppButtonStyles.headerIcon(),
                icon: const Icon(AppIcons.qrCode),
              ),
          ],
          child: snapshot.connectionState == ConnectionState.waiting
              ? const LoadingView()
              : snapshot.hasError
              ? const ErrorView(message: 'Could not load this order.')
              : order == null
              ? const EmptyView(
                  title: 'Order not found',
                  icon: AppIcons.searchOff,
                )
              : _buildBody(context, order),
        );
      },
    );
  }

  Widget _buildBody(BuildContext context, WashOrder order) {
    final theme = Theme.of(context);
    final next = order.status.next;
    return ListView(
      children: [
        if (order.status == OrderStatus.claimed) ...[
          const CalloutBox(
            tone: AppPillTone.accent,
            child: Text('This order was already claimed.'),
          ),
          const SizedBox(height: 16),
        ],
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      order.customerName,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  OrderStatusPill(status: order.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                order.customerPhone,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: AppColors.muted,
                ),
              ),
              const Divider(height: 24),
              KeyValueRow(
                'Weight and loads',
                '${formatWeight(order.weightKg)} kg · ${formatLoads(order.loads)}',
              ),
              KeyValueRow(
                'Services',
                [
                  if (order.services.washDry) 'Wash and dry',
                  if (order.services.bleach) 'Bleach',
                  if (order.services.foldPack) 'Fold and pack',
                  for (final line in order.softener)
                    '${line.brandName} x${line.qty}',
                ].join(', '),
              ),
              KeyValueRow(
                'Est. ready',
                order.estimatedReadyAt == null
                    ? 'Not set'
                    : formatDateTime(order.estimatedReadyAt!),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: EditPencilButton(
                  label: 'Edit',
                  onPressed: () => _editReadyAt(order),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Price'),
              const SizedBox(height: 8),
              KeyValueRow(
                'Wash (${formatLoads(order.loads)})',
                formatPeso(order.washPrice),
              ),
              KeyValueRow('Add-ons', formatPeso(order.addOnsPrice)),
              KeyValueRow('Softener', formatPeso(order.softenerPrice)),
              KeyValueRow('Estimated total', formatPeso(order.estimatedTotal)),
              for (final fee in order.extraFees)
                KeyValueRow(fee.label, formatPeso(fee.amount)),
              const Divider(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Total',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    formatPeso(order.total),
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  AppPill(
                    order.priceFinal ? 'Final price' : 'Not final yet',
                    tone: order.priceFinal
                        ? AppPillTone.success
                        : AppPillTone.warning,
                  ),
                  const SizedBox(width: 8),
                  AppPill(
                    order.paymentStatus == PaymentStatus.paid
                        ? 'Paid (cash)'
                        : 'Unpaid',
                    tone: order.paymentStatus == PaymentStatus.paid
                        ? AppPillTone.success
                        : AppPillTone.warning,
                  ),
                ],
              ),
              if (!order.priceFinal) ...[
                const SizedBox(height: 8),
                Text(
                  'Add a drying fee for thick items if needed, then finalize.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Stage'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final status in OrderStatus.values)
                    AppChoiceChip(
                      label: status.shortLabel,
                      selected: order.status == status,
                      onSelected: (_) => _setStatus(order, status),
                    ),
                ],
              ),
              if (!context.read<AuthProvider>().isAdmin)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Backward moves are admin only.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              if (next != null)
                AppPrimaryButton(
                  next == OrderStatus.claimed
                      ? 'Mark claimed'
                      : 'Move to ${next.shortLabel.toLowerCase()}',
                  busy: _busy,
                  onPressed: () => _setStatus(order, next),
                ),
              if (next == OrderStatus.claimed &&
                  (!order.priceFinal ||
                      order.paymentStatus != PaymentStatus.paid)) ...[
                const SizedBox(height: 8),
                const CalloutBox(
                  tone: AppPillTone.warning,
                  child: Text(
                    'Finalize the price and record cash payment before claiming.',
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (!order.priceFinal) ...[
          AppOutlinedButton(
            'Add extra fee',
            icon: AppIcons.add,
            onPressed: () => context.push('/staff/orders/${order.id}/fee'),
          ),
          const SizedBox(height: 10),
          AppOutlinedButton(
            'Finalize price',
            icon: AppIcons.lock,
            onPressed: _busy ? null : () => _finalize(order),
          ),
          const SizedBox(height: 10),
        ],
        if (order.priceFinal && order.paymentStatus == PaymentStatus.unpaid)
          AppPrimaryButton(
            'Mark as paid (cash)',
            icon: AppIcons.payments,
            busy: _busy,
            onPressed: () => _markPaid(order),
          ),
        if (order.priceFinal && order.paymentStatus == PaymentStatus.paid)
          const CalloutBox(
            child: Text('Paid in cash. The price is final and locked.'),
          ),
        const SizedBox(height: 10),
        AppOutlinedButton(
          'Call customer',
          icon: AppIcons.call,
          onPressed: order.customerPhone.trim().isEmpty
              ? null
              : () => _callCustomer(order),
        ),
        const SizedBox(height: 10),
        AppOutlinedButton(
          'Show QR slip',
          icon: AppIcons.qrCode,
          onPressed: () => context.push('/staff/orders/${order.id}/slip'),
        ),
        const SizedBox(height: 20),
        const SectionTitle('Status history'),
        const SizedBox(height: 8),
        StreamBuilder<List<StatusHistoryEntry>>(
          stream: _historyStream,
          builder: (context, historySnapshot) {
            final history =
                historySnapshot.data ?? const <StatusHistoryEntry>[];
            if (history.isEmpty) {
              return Text(
                'No status changes recorded yet.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.muted,
                ),
              );
            }
            return AppCard(
              child: Column(
                children: [
                  for (var i = 0; i < history.length; i++) ...[
                    Row(
                      children: [
                        const Icon(
                          AppIcons.circle,
                          size: 8,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            history[i].status.label,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Text(
                          history[i].at == null
                              ? ''
                              : formatDateTime(history[i].at!),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                    if (i != history.length - 1) const SizedBox(height: 10),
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
