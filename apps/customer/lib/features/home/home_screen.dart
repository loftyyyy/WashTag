import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../core/services/settings_service.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/qr_code_icon.dart';

const _staffLoginUrl = String.fromEnvironment(
  'STAFF_LOGIN_URL',
  defaultValue: 'https://washtag-b1212.web.app/login',
);

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _openStaffLogin(BuildContext context) async {
    var launched = false;
    try {
      launched = await launchUrl(
        Uri.parse(_staffLoginUrl),
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      // Fall through to the message below.
    }
    if (!launched && context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(content: Text('Could not open staff login.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settingsService = context.read<SettingsService>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: AppLogo(height: 42),
                  ),
                  const SizedBox(height: 34),
                  Text(
                    'LAUNDRY, SIMPLIFIED',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.accentText,
                      letterSpacing: 1.8,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Track your laundry',
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder<Map<String, dynamic>?>(
                    stream: settingsService.watchPublicShop(),
                    builder: (context, snapshot) {
                      final shopName =
                          snapshot.data?['shopName'] as String? ??
                          'WashTag Laundry';
                      return Text(
                        shopName,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: AppColors.muted,
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.accentSoft,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.accentSoft),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                alignment: Alignment.centerLeft,
                                fit: BoxFit.scaleDown,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: AppColors.border),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                        width: 6,
                                        height: 6,
                                        decoration: const BoxDecoration(
                                          color: AppColors.accent,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Live updates',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              color: AppColors.accentText,
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'One scan away',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  color: AppColors.accentText,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Scan the QR code on your claim slip to see '
                                'every stage of your order.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppColors.accentText,
                                  height: 1.45,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Container(
                          width: 88,
                          height: 88,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: const QrCodeIcon(
                            size: 64,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton.icon(
                    onPressed: () => context.push('/scan'),
                    icon: const Icon(Icons.qr_code_scanner, size: 20),
                    label: const Text('Scan QR code'),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => context.push('/upload'),
                    icon: const Icon(Icons.image_outlined, size: 20),
                    label: const Text('Upload QR code from gallery'),
                  ),
                  const SizedBox(height: 8),
                  Center(
                    child: TextButton(
                      onPressed: () => _openStaffLogin(context),
                      child: const Text('Shop staff? Log in'),
                    ),
                  ),
                  const SizedBox(height: 20),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    child: Column(
                      children: const [
                        _FeatureRow(
                          icon: Icons.bolt_outlined,
                          title: 'Live order status',
                          detail:
                              'Washing, drying and ready updates appear '
                              'without refreshing.',
                        ),
                        Divider(),
                        _FeatureRow(
                          icon: Icons.payments_outlined,
                          title: 'Cash at pickup',
                          detail: 'No online payment and no account to create.',
                        ),
                        Divider(),
                        _FeatureRow(
                          icon: Icons.receipt_long_outlined,
                          title: 'Keep your claim slip',
                          detail: 'Your QR code is the key to your order.',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Center(
                    child: Text(
                      'Questions? Call the shop from your tracking screen.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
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

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.accentSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: AppColors.accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
