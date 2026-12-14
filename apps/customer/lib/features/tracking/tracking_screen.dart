import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../core/models/tracking_order.dart';
import '../../core/services/tracking_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/token_parser.dart';
import '../../core/widgets/app_widgets.dart';
import 'not_found_screen.dart';

class TrackingScreen extends StatelessWidget {
  const TrackingScreen({super.key, required this.token});

  final String token;

  @override
  Widget build(BuildContext context) {
    if (!isValidTrackingToken(token)) {
      return const NotFoundScreen();
    }
    final trackingService = context.read<TrackingService>();
    return Scaffold(
      backgroundColor: AppColors.trackingTopBar,
      appBar: _buildAppBar(context),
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

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.trackingTopBar.withValues(alpha: 0.95),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 58,
      leadingWidth: 56,
      titleSpacing: 0,
      leading: Center(
        child: SizedBox(
          width: 36,
          height: 36,
          child: IconButton(
            tooltip: 'Back',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints.tightFor(width: 36, height: 36),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.of(context).maybePop();
              } else {
                context.go('/');
              }
            },
            icon: const Icon(Icons.arrow_back, size: 20),
            style: ButtonStyle(
              foregroundColor: const WidgetStatePropertyAll(AppColors.ink),
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.pressed) ||
                    states.contains(WidgetState.focused)) {
                  return AppColors.secondaryHover;
                }
                return Colors.transparent;
              }),
              overlayColor: const WidgetStatePropertyAll(Colors.transparent),
              shape: const WidgetStatePropertyAll(CircleBorder()),
            ),
          ),
        ),
      ),
      title: Text(
        'Order tracking',
        style: AppTypography.metric(context, size: 20, color: AppColors.ink),
      ),
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: Color(0x80BDC9C6)),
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
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          children: [
            Row(
              children: [
                _OrderIdPill(orderNumber: tracking.orderNumber),
                const Spacer(),
                const _LivePill(),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              'Hi, ${tracking.firstName}!',
              style: AppTypography.metric(
                context,
                size: 28,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tracking.shopName,
              style: AppTypography.ui(
                context,
                size: 14,
                color: AppColors.muted,
              ),
            ),
            const SizedBox(height: 22),
            _TrackingCard(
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
                  const Divider(height: 24, color: Color(0x80BDC9C6)),
                  _MetaRow('Services', tracking.summary),
                  if (tracking.maskedPhone.isNotEmpty)
                    _MetaRow('Contact', tracking.maskedPhone),
                  if (tracking.estimatedReadyAt != null)
                    _MetaRow(
                      'Est. ready',
                      formatDateTime(tracking.estimatedReadyAt!),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _TrackingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order progress',
                    style: AppTypography.metric(
                      context,
                      size: 17,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 18),
                  for (var i = 0; i < TrackingStatus.values.length; i++)
                    _ProgressStep(
                      status: TrackingStatus.values[i],
                      currentIndex: tracking.status.index,
                      isLast: i == TrackingStatus.values.length - 1,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _TrackingCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          tracking.totalLabel,
                          style: AppTypography.ui(
                            context,
                            size: 13.5,
                            color: AppColors.muted,
                          ),
                        ),
                      ),
                      _PriceStatusPill(finalPrice: tracking.priceFinal),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    formatPeso(tracking.displayTotal),
                    style: AppTypography.metric(
                      context,
                      size: 28,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const _CashAtPickupPill(),
                  if (!tracking.priceFinal) ...[
                    const SizedBox(height: 12),
                    Text(
                      'A drying fee may be added for thick items before pickup.',
                      style: AppTypography.ui(
                        context,
                        size: 12.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            _CallShopButton(
              onPressed: tracking.shopPhone.isEmpty ? null : _callShop,
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Show this screen at pickup.',
                style: AppTypography.ui(
                  context,
                  size: 12.5,
                  color: AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackingCard extends StatelessWidget {
  const _TrackingCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x99BDC9C6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D0F2A2E),
            blurRadius: 16,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _OrderIdPill extends StatelessWidget {
  const _OrderIdPill({required this.orderNumber});

  final int orderNumber;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.secondaryBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x120F2A2E),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        'Order #$orderNumber',
        style: AppTypography.orderId(context, size: 14),
      ),
    );
  }
}

class _LivePill extends StatelessWidget {
  const _LivePill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.successSurface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.successDot,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Live',
            style: AppTypography.ui(
              context,
              size: 12.5,
              weight: FontWeight.w600,
              color: AppColors.successText,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  const _InfoBlock({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.ui(context, size: 12.5, color: AppColors.muted),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: AppTypography.metric(context, size: 20, color: AppColors.ink),
        ),
      ],
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTypography.ui(
                context,
                size: 13.5,
                color: AppColors.muted,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTypography.ui(
                context,
                size: 13.5,
                weight: FontWeight.w500,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressStep extends StatelessWidget {
  const _ProgressStep({
    required this.status,
    required this.currentIndex,
    required this.isLast,
  });

  final TrackingStatus status;
  final int currentIndex;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final index = status.index;
    final complete = index < currentIndex;
    final current = index == currentIndex;
    final lineColor = complete ? AppColors.primaryAction : AppColors.border;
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
                      ? AppColors.primaryAction
                      : current
                      ? AppColors.secondaryHover
                      : AppColors.surface,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: complete || current
                        ? AppColors.primaryAction
                        : AppColors.muted.withValues(alpha: 0.45),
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
                              color: AppColors.primaryAction,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      )
                    : null,
              ),
              if (!isLast)
                Expanded(child: Container(width: 2, color: lineColor)),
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
                    style: AppTypography.ui(
                      context,
                      size: 15,
                      weight: current
                          ? FontWeight.w700
                          : complete
                          ? FontWeight.w500
                          : FontWeight.w400,
                      color: complete || current
                          ? AppColors.ink
                          : AppColors.muted,
                    ),
                  ),
                  if (current)
                    Text(
                      'Current stage',
                      style: AppTypography.ui(
                        context,
                        size: 12.5,
                        weight: FontWeight.w500,
                        color: AppColors.primaryAction,
                      ),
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

class _PriceStatusPill extends StatelessWidget {
  const _PriceStatusPill({required this.finalPrice});

  final bool finalPrice;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: finalPrice ? AppColors.successSurface : AppColors.warningSurface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        finalPrice ? 'Final price' : 'Not final yet',
        style: AppTypography.ui(
          context,
          size: 12,
          weight: FontWeight.w600,
          color: finalPrice ? AppColors.successText : AppColors.warningText,
        ),
      ),
    );
  }
}

class _CashAtPickupPill extends StatelessWidget {
  const _CashAtPickupPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.secondaryHover,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Cash at pickup',
        style: AppTypography.ui(
          context,
          size: 12.5,
          weight: FontWeight.w600,
          color: AppColors.primaryAction,
        ),
      ),
    );
  }
}

class _CallShopButton extends StatefulWidget {
  const _CallShopButton({required this.onPressed});

  final Future<void> Function()? onPressed;

  @override
  State<_CallShopButton> createState() => _CallShopButtonState();
}

class _CallShopButtonState extends State<_CallShopButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final foreground = enabled
        ? AppColors.primaryAction
        : AppColors.muted.withValues(alpha: 0.55);
    return MouseRegion(
      onEnter: (_) {
        if (enabled) setState(() => _hovered = true);
      },
      onExit: (_) {
        if (_hovered) setState(() => _hovered = false);
      },
      child: AnimatedScale(
        scale: _pressed ? 0.98 : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          height: 52,
          decoration: BoxDecoration(
            color: _hovered && enabled
                ? AppColors.secondaryHover
                : AppColors.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: enabled
                  ? AppColors.secondaryBorder
                  : AppColors.secondaryBorder.withValues(alpha: 0.5),
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: enabled ? () => widget.onPressed!() : null,
              onHighlightChanged: (value) {
                if (_pressed != value) setState(() => _pressed = value);
              },
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.call_outlined, size: 19, color: foreground),
                  const SizedBox(width: 8),
                  Text(
                    'Call shop',
                    style: AppTypography.ui(
                      context,
                      size: 14,
                      weight: FontWeight.w600,
                      color: foreground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
