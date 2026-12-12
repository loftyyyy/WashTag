import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/theme.dart';
import '../../core/models/order.dart';
import '../../core/models/shop_settings.dart';
import '../../core/services/order_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/services/token_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';

class QrSlipScreen extends StatefulWidget {
  const QrSlipScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<QrSlipScreen> createState() => _QrSlipScreenState();
}

class _QrSlipScreenState extends State<QrSlipScreen> {
  final _slipKey = GlobalKey();
  late final Stream<WashOrder?> _orderStream;
  bool _streamReady = false;
  bool _sharing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streamReady) return;
    _streamReady = true;
    _orderStream = context.read<OrderService>().watchOrder(widget.orderId);
  }

  String _url(WashOrder order) =>
      TrackingTokenService.trackingUrl(order.trackingToken);

  Future<void> _print(WashOrder order, ShopSettings settings) async {
    final url = _url(order);
    await Printing.layoutPdf(
      name: 'WashTag-slip-${order.orderNumber}',
      onLayout: (format) async {
        final doc = pw.Document();
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a5,
            margin: const pw.EdgeInsets.all(32),
            build: (context) => pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  settings.shopName,
                  style: pw.TextStyle(
                    fontSize: 20,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text('Laundry claim slip'),
                pw.SizedBox(height: 16),
                pw.BarcodeWidget(
                  barcode: pw.Barcode.qrCode(),
                  data: url,
                  width: 150,
                  height: 150,
                ),
                pw.SizedBox(height: 16),
                pw.Text(
                  'Order #${order.orderNumber}',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(order.customerName),
                pw.Text(
                  '${formatWeight(order.weightKg)} kg · ${formatLoads(order.loads)}',
                ),
                if (order.estimatedReadyAt != null)
                  pw.Text(
                    'Est. ready: ${formatDateTime(order.estimatedReadyAt!)}',
                  ),
                pw.SizedBox(height: 16),
                pw.Text(
                  'Scan to track your laundry. Cash at pickup.',
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 10),
                ),
              ],
            ),
          ),
        );
        return doc.save();
      },
    );
  }

  Future<void> _shareImage(WashOrder order, ShopSettings settings) async {
    setState(() => _sharing = true);
    try {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      final boundary =
          _slipKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;
      final ui.Image image = await boundary.toImage(pixelRatio: 3);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final bytes = byteData.buffer.asUint8List();
      final directory = await getTemporaryDirectory();
      final file = File(
        '${directory.path}/washtag-slip-${order.orderNumber}.png',
      );
      await file.writeAsBytes(bytes);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text:
              'WashTag claim slip #${order.orderNumber} — scan to track your laundry.',
          subject: 'WashTag slip #${order.orderNumber}',
        ),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>().settings;
    return Scaffold(
      appBar: AppBar(title: const Text('QR slip')),
      body: SafeArea(
        child: StreamBuilder<WashOrder?>(
          stream: _orderStream,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingView();
            }
            final order = snapshot.data;
            if (order == null) {
              return const ErrorView(message: 'Order not found.');
            }
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                RepaintBoundary(
                  key: _slipKey,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        Text(
                          settings.shopName,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Laundry claim slip',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                        const SizedBox(height: 16),
                        QrImageView(
                          data: _url(order),
                          version: QrVersions.auto,
                          size: 190,
                          backgroundColor: Colors.white,
                        ),
                        const SizedBox(height: 16),
                        AppPill('Order #${order.orderNumber}'),
                        const SizedBox(height: 12),
                        Text(
                          order.customerName,
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${formatWeight(order.weightKg)} kg · ${formatLoads(order.loads)}',
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: AppColors.muted),
                        ),
                        if (order.estimatedReadyAt != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Est. ready ${formatDateTime(order.estimatedReadyAt!)}',
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: AppColors.muted),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Text(
                          'Scan to track your laundry.\nCash at pickup.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                AppPrimaryButton(
                  'Print slip',
                  icon: Icons.print_outlined,
                  onPressed: () => _print(order, settings),
                ),
                const SizedBox(height: 12),
                AppOutlinedButton(
                  _sharing ? 'Sharing…' : 'Share as image',
                  icon: Icons.share_outlined,
                  onPressed: _sharing ? null : () => _shareImage(order, settings),
                ),
                const SizedBox(height: 12),
                Center(
                  child: TextButton(
                    onPressed: () => context.go('/staff/orders'),
                    child: const Text('Done'),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
