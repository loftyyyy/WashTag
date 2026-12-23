import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../app/theme.dart';
import '../../core/utils/token_parser.dart';
import '../../core/widgets/app_widgets.dart';

class UploadScreen extends StatefulWidget {
  const UploadScreen({super.key, this.pickImage, this.decodeToken});

  final Future<XFile?> Function()? pickImage;
  final Future<String?> Function(String path)? decodeToken;

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _picker = ImagePicker();
  MobileScannerController? _scanner;
  Uint8List? _imageBytes;
  String? _token;
  String? _error;
  bool _reading = false;

  @override
  void initState() {
    super.initState();
    if (widget.decodeToken == null) {
      _scanner = MobileScannerController();
    }
  }

  @override
  void dispose() {
    _scanner?.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final picked = widget.pickImage != null
        ? await widget.pickImage!()
        : await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() {
      _token = null;
      _error = null;
      _reading = true;
    });
    try {
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() => _imageBytes = bytes);
      String? token;
      if (widget.decodeToken != null) {
        token = await widget.decodeToken!(picked.path);
      } else {
        final capture = await _scanner!.analyzeImage(picked.path);
        for (final barcode in capture?.barcodes ?? const <Barcode>[]) {
          final raw = barcode.rawValue;
          if (raw == null) continue;
          token = extractTrackingToken(raw);
          if (token != null) break;
        }
      }
      if (!mounted) return;
      setState(() {
        _token = token;
        _error = token == null
            ? 'No WashTag QR code found in that image. Try a clearer photo of the slip.'
            : null;
        _reading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not read that image. Try another photo.';
        _reading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Upload QR code'),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, color: AppColors.border),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Choose a photo of your claim slip.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: AppColors.muted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_imageBytes != null)
                    Container(
                      height: 280,
                      width: double.infinity,
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Image.memory(_imageBytes!, fit: BoxFit.cover),
                    )
                  else
                    Container(
                      height: 280,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.image_outlined,
                            size: 40,
                            color: AppColors.muted,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'No image chosen yet',
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (_reading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: LinearProgressIndicator(minHeight: 3),
                    ),
                  if (_token != null)
                    Row(
                      children: [
                        const AppPill(
                          'QR code found',
                          tone: AppPillTone.success,
                          showDot: true,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Order ready to view',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    CalloutBox(
                      tone: AppPillTone.warning,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline, size: 18),
                          const SizedBox(width: 8),
                          Expanded(child: Text(_error!)),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  AppOutlinedButton(
                    _imageBytes == null
                        ? 'Choose an image'
                        : 'Choose another image',
                    onPressed: _pick,
                    icon: Icons.photo_library_outlined,
                  ),
                  if (_token != null) ...[
                    const SizedBox(height: 12),
                    AppPrimaryButton(
                      'View my order',
                      onPressed: () =>
                          context.pushReplacement('/track/$_token'),
                      icon: Icons.arrow_forward,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Center(
                    child: TextButton(
                      onPressed: () => context.go('/'),
                      child: const Text('Back to home'),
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
