import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../core/models/order.dart';
import '../../core/models/tracking_order.dart';
import '../../core/services/order_service.dart';
import '../../core/services/token_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import 'not_found_screen.dart';

class TrackingScreen extends StatelessWidget {
  const TrackingScreen({super.key, required this.token});

  final String token;

  @override
  Widget build(BuildContext context) {
    if (!TrackingTokenService.isValid(token)) {
      return const NotFoundScreen();
    }
    final trackingService = context.read<TrackingService>();
    return Scaffold(
      appBar: AppBar(title: const Text('Order tracking')),
      body: StreamBuilder<TrackingOrder?>(
        stream: trackingService.watch(token),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView(message: 'Loading your order…');
          }
          if (snapshot.hasError || !snapshot.hasData || snapshot.data == null) {
            return const NotFoundScreen();
          }
          final tracking = snapshot.data!;
          if (tracking.isExpired) return const NotFoundScreen();
          return _TrackingBody(tracking: tracking);
        },
      ),
    );
  }
}

class _TrackingBody extends StatelessWidget {
  const _TrackingBody({required this.tracking});

  final TrackingOrder tracking;

  Future<void> _callShop() async {
    final phone = tracking.shopPhone.replaceAll(RegExp(r'\s'), '');
    if (phone.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: phone);
    if (!await launchUrl(uri)) {
      // The dialer may not exist on a tablet or emulator.
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Row(
          children: [
            AppPill('Order #${tracking.orderNumber}'),
            const Spacer(),
            const AppPill('Live', tone: AppPillTone.success),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Hi, ${tracking.firstName}!',
          style: theme.textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          tracking.shopName,
          style: theme.textTheme.bodyMedium?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: _InfoBlock(
                      label: 'Weight',
                      value: '${formatWeight(tracking.weightKg)} kg',
                    ),
                  ),
                  Expanded(
                    child: _InfoBlock(
                      label: 'Loads',
                      value: formatLoads(tracking.loads),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24),
              KeyValueRow('Services', tracking.summary),
              if (tracking.maskedPhone.isNotEmpty)
                KeyValueRow('Contact', tracking.maskedPhone),
              if (tracking.estimatedReadyAt != null)
                KeyValueRow(
                  'Est. ready',
                  formatDateTime(tracking.estimatedReadyAt!),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Progress'),
              const SizedBox(height: 16),
              for (var i = 0; i < OrderStatus.values.length; i++)
                _ProgressStep(
                  status: OrderStatus.values[i],
                  currentIndex: tracking.status.index,
                  isLast: i == OrderStatus.values.length - 1,
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      tracking.totalLabel,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: AppColors.muted),
                    ),
                  ),
                  AppPill(
                    tracking.priceFinal ? 'Final price' : 'Not final yet',
                    tone: tracking.priceFinal
                        ? AppPillTone.success
                        : AppPillTone.warning,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                formatPeso(tracking.displayTotal),
                style: theme.textTheme.headlineMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              const AppPill('Cash at pickup', tone: AppPillTone.accent),
              if (!tracking.priceFinal) ...[
                const SizedBox(height: 12),
                Text(
                  'A drying fee may be added for thick items before pickup.',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppOutlinedButton(
          'Call shop',
          icon: Icons.call_outlined,
          onPressed: tracking.shopPhone.isEmpty ? null : _callShop,
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            'Show this screen to staff when you pick up.',
            style:
                theme.textTheme.bodySmall?.copyWith(color: AppColors.muted),
          ),
        ),
      ],
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(color: AppColors.muted),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _ProgressStep extends StatelessWidget {
  const _ProgressStep({
    required this.status,
    required this.currentIndex,
    required this.isLast,
  });

  final OrderStatus status;
  final int currentIndex;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final index = status.index;
    final complete = index < currentIndex;
    final current = index == currentIndex;
    final color = complete || current ? AppColors.accent : AppColors.border;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: complete
                      ? AppColors.accent
                      : current
                          ? AppColors.accentSoft
                          : AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: complete || current
                        ? AppColors.accent
                        : AppColors.border,
                    width: 2,
                  ),
                ),
                child: complete
                    ? const Icon(Icons.check, size: 15, color: Colors.white)
                    : current
                        ? const Center(
                            child: SizedBox(
                              width: 8,
                              height: 8,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                          )
                        : null,
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: color),
                ),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.label,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight:
                          current ? FontWeight.w600 : FontWeight.w500,
                      color: complete || current
                          ? AppColors.ink
                          : AppColors.muted,
                    ),
                  ),
                  if (current)
                    Text(
                      'Current stage',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: AppColors.accentText),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
