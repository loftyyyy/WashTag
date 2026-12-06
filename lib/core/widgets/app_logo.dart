import 'package:flutter/material.dart';

/// Brand header mark from `assets/logo/washtag_mark.png`.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.height = 32});

  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/logo/washtag_mark.png',
        height: height,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
        gaplessPlayback: true,
        semanticLabel: 'WashTag',
      );
}
