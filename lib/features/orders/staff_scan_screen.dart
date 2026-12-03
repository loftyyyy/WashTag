import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/services/order_service.dart';
import '../../core/utils/token_parser.dart';
import '../../core/widgets/app_widgets.dart';

typedef StaffScannerBuilder = Widget Function(
  BuildContext context,
  ValueChanged<String> onDetect,
  VoidCallback onRetry,
);

class StaffScanScreen extends StatefulWidget {
  const StaffScanScreen({super.key, this.scannerBuilder, this.orderService});

  final StaffScannerBuilder? scannerBuilder;
  final OrderService? orderService;

  @override
  State<StaffScanScreen> createState() => _StaffScanScreenState();
}

class _StaffScanScreenState extends State<StaffScanScreen> {
  MobileScannerController? _controller;
  Timer? _resumeTimer;
  bool _processing = false;
  bool _paused = false;
  bool _showScanAgain = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    if (widget.scannerBuilder == null) {
      _controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
      );
    }
  }

  @override
  void dispose() {
    _resumeTimer?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _handleRaw(String raw) {
    if (_processing || _paused) return;
    final token = extractTrackingToken(raw);
    if (token == null) {
      _showInvalid();
      return;
    }
    _lookup(token);
  }

  void _showInvalid() {
    setState(() {
      _paused = true;
      _processing = false;
      _message = "This isn't a WashTag QR code.";
      _showScanAgain = false;
    });
    _stopCamera();
    _resumeTimer?.cancel();
    _resumeTimer = Timer(const Duration(seconds: 2), _resumeScanning);
  }

  Future<void> _lookup(String token) async {
    setState(() {
      _processing = true;
      _paused = true;
      _message = null;
      _showScanAgain = false;
    });
    final service = widget.orderService ?? context.read<OrderService>();
    await _stopCamera();
    try {
      final order = await service.findByTrackingToken(token);
      if (!mounted) return;
      if (order == null) {
        setState(() {
          _processing = false;
          _paused = true;
          _message = 'No order found for this QR code.';
          _showScanAgain = true;
        });
        return;
      }
      context.pushReplacement('/staff/orders/${order.id}');
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _processing = false;
        _paused = true;
        _message =
            'Could not check this QR code. Check your connection and try again.';
        _showScanAgain = true;
      });
    }
  }

  Future<void> _resumeScanning() async {
    _resumeTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _processing = false;
      _paused = false;
      _message = null;
      _showScanAgain = false;
    });
    final controller = _controller;
    if (controller != null) {
      try {
        await controller.start();
      } catch (_) {
        // The scanner widget shows the camera error and retry action.
      }
    }
  }

  Future<void> _stopCamera() async {
    final controller = _controller;
    if (controller == null) return;
    try {
      await controller.stop();
    } catch (_) {
      // Already stopped or disposed; detection guard still prevents duplicates.
    }
  }

  void _cancel() => context.go('/staff/orders');

  Widget _scannerPreview() {
    final builder = widget.scannerBuilder;
    if (builder != null) {
      return builder(context, _handleRaw, _resumeScanning);
    }
    return MobileScanner(
      controller: _controller,
      onDetect: (capture) {
        for (final barcode in capture.barcodes) {
          final raw = barcode.rawValue;
          if (raw != null) _handleRaw(raw);
          if (_processing || _paused) return;
        }
      },
      errorBuilder: (context, error) =>
          StaffScannerCameraError(onRetry: _resumeScanning),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan QR'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: TextButton(
              onPressed: _cancel,
              style: TextButton.styleFrom(foregroundColor: AppColors.muted),
              child: const Text('Cancel'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: ColoredBox(
                    color: AppColors.ink,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _scannerPreview(),
                        const IgnorePointer(
                          child: Center(
                            child: SizedBox(
                              width: 240,
                              height: 240,
                              child: CustomPaint(
                                painter: _StaffCornerPainter(),
                              ),
                            ),
                          ),
                        ),
                        if (_processing)
                          ColoredBox(
                            color: AppColors.ink.withValues(alpha: 0.55),
                            child: const Center(
                              child: CircularProgressIndicator(
                                color: AppColors.surface,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                "Align the customer's QR code inside the frame.",
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppColors.muted),
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                CalloutBox(
                  tone: AppPillTone.warning,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(_message!)),
                    ],
                  ),
                ),
                if (_showScanAgain) ...[
                  const SizedBox(height: 12),
                  AppPrimaryButton(
                    'Scan again',
                    onPressed: _resumeScanning,
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class StaffScannerCameraError extends StatelessWidget {
  const StaffScannerCameraError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.no_photography_outlined,
              color: AppColors.surface,
              size: 36,
            ),
            const SizedBox(height: 12),
            Text(
              'Camera access is needed to scan QR codes.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: AppColors.surface,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 200,
              child: AppPrimaryButton('Try again', onPressed: onRetry),
            ),
          ],
        ),
      ),
    );
  }
}

class _StaffCornerPainter extends CustomPainter {
  const _StaffCornerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.surface
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const length = 34.0;
    final corners = [
      [Offset(0, length), Offset.zero, Offset(length, 0)],
      [
        Offset(size.width - length, 0),
        Offset(size.width, 0),
        Offset(size.width, length),
      ],
      [
        Offset(size.width, size.height - length),
        Offset(size.width, size.height),
        Offset(size.width - length, size.height),
      ],
      [
        Offset(0, size.height - length),
        Offset(0, size.height),
        Offset(length, size.height),
      ],
    ];
    for (final corner in corners) {
      canvas.drawPath(
        Path()
          ..moveTo(corner[0].dx, corner[0].dy)
          ..lineTo(corner[1].dx, corner[1].dy)
          ..lineTo(corner[2].dx, corner[2].dy),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
