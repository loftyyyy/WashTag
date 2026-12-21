import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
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
  const StaffScanScreen({
    super.key,
    this.scannerBuilder,
    this.orderService,
    this.analyzeImage,
  });

  final StaffScannerBuilder? scannerBuilder;
  final OrderService? orderService;
  final Future<BarcodeCapture?> Function(String path)? analyzeImage;

  @override
  State<StaffScanScreen> createState() => _StaffScanScreenState();
}

class _StaffScanScreenState extends State<StaffScanScreen> {
  MobileScannerController? _controller;
  final _picker = ImagePicker();
  Timer? _resumeTimer;
  bool _processing = false;
  bool _uploading = false;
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
    _resumeTimer?.cancel();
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

  Future<void> _uploadFromGallery() async {
    if (_processing || _uploading) return;
    _resumeTimer?.cancel();
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    setState(() {
      _uploading = true;
      _message = null;
      _showScanAgain = false;
    });
    await _stopCamera();
    String? token;
    try {
      final capture = widget.analyzeImage != null
          ? await widget.analyzeImage!(picked.path)
          : await _controller?.analyzeImage(picked.path);
      for (final barcode in capture?.barcodes ?? const <Barcode>[]) {
        final raw = barcode.rawValue;
        if (raw == null) continue;
        token = extractTrackingToken(raw);
        if (token != null) break;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _paused = true;
        _message = 'Could not read that image. Try another photo.';
        _showScanAgain = true;
      });
      return;
    }
    if (!mounted) return;
    setState(() => _uploading = false);
    if (token == null) {
      _showInvalid();
      return;
    }
    await _lookup(token);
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
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          _scannerPreview(),
          if (_processing || _uploading)
            ColoredBox(
              color: AppColors.ink.withValues(alpha: 0.55),
              child: const Center(
                child: CircularProgressIndicator(color: AppColors.surface),
              ),
            ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Cancel',
                        onPressed: _cancel,
                        icon: const Icon(
                          AppIcons.close,
                          color: AppColors.surface,
                        ),
                      ),
                      const Spacer(),
                      const Text(
                        'Scan QR',
                        style: TextStyle(
                          color: AppColors.surface,
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
                const Spacer(),
                const IgnorePointer(child: _StaffScanFrame()),
                const SizedBox(height: 16),
                Flexible(
                  fit: FlexFit.loose,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          "Align the customer's QR code inside the frame.",
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: AppColors.surface),
                        ),
                        if (_message != null) ...[
                          const SizedBox(height: 12),
                          CalloutBox(
                            tone: AppPillTone.warning,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(AppIcons.info, size: 18),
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
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: _processing || _uploading
                                ? null
                                : _uploadFromGallery,
                            icon: const Icon(AppIcons.image, size: 20),
                            label: const Text('Upload QR code from gallery'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.surface,
                              backgroundColor: Colors.black.withValues(
                                alpha: 0.45,
                              ),
                              overlayColor: AppColors.surface.withValues(
                                alpha: 0.12,
                              ),
                              side: const BorderSide(
                                color: AppColors.surface,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _cancel,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.surface,
                          ),
                          child: const Text('Cancel'),
                        ),
                      ],
                    ),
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

class _StaffScanFrame extends StatelessWidget {
  const _StaffScanFrame();

  @override
  Widget build(BuildContext context) => const SizedBox(
        width: 250,
        height: 250,
        child: CustomPaint(painter: _StaffCornerPainter()),
      );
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
              AppIcons.noPhotography,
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
      ..color = AppColors.accent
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
