import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../core/widgets/app_widgets.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.error, this.onRetry});

  final Object? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final logoWidth = (width * 0.94).clamp(300.0, 600.0).toDouble();
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  // Asset has large internal padding; scale it up so the mark
                  // and tagline fill more of the launch screen.
                  scale: 1.35,
                  child: Image.asset(
                    'assets/logo/LogoWithTagLine@2x.png',
                    width: logoWidth,
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.high,
                    gaplessPlayback: true,
                    semanticLabel: 'WashTag. Scan. Track. Pick up.',
                  ),
                ),
                if (error != null) ...[
                  const SizedBox(height: 32),
                  Text(
                    'Could not start WashTag.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Check your connection and try again.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(color: AppColors.muted),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: 220,
                    child: AppOutlinedButton(
                      'Try again',
                      onPressed: onRetry,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
