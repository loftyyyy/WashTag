import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/order.dart';
import '../../core/models/shop_settings.dart';
import '../../core/services/order_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';

class AddFeeScreen extends StatefulWidget {
  const AddFeeScreen({super.key, required this.orderId});

  final String orderId;

  @override
  State<AddFeeScreen> createState() => _AddFeeScreenState();
}

class _AddFeeScreenState extends State<AddFeeScreen> {
  final _customLabel = TextEditingController();
  final _customAmount = TextEditingController();
  final Set<String> _selectedPresets = {};
  late final Stream<WashOrder?> _orderStream;
  bool _streamReady = false;
  bool _initializedFor = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streamReady) return;
    _streamReady = true;
    _orderStream = context.read<OrderService>().watchOrder(widget.orderId);
  }

  @override
  void dispose() {
    _customLabel.dispose();
    _customAmount.dispose();
    super.dispose();
  }

  void _initialize(WashOrder order, ShopSettings settings) {
    if (_initializedFor) return;
    _initializedFor = true;
    for (final fee in order.extraFees) {
      ExtraFeePreset? matched;
      for (final preset in settings.extraFeePresets) {
        if (preset.label == fee.label && preset.amount == fee.amount) {
          matched = preset;
          break;
        }
      }
      if (matched != null) {
        _selectedPresets.add(matched.id);
      } else if (_customLabel.text.isEmpty && _customAmount.text.isEmpty) {
        _customLabel.text = fee.label;
        _customAmount.text = '${fee.amount}';
      }
    }
  }

  List<ExtraFee> _fees(ShopSettings settings) {
    final fees = <ExtraFee>[];
    for (final preset in settings.extraFeePresets) {
      if (_selectedPresets.contains(preset.id)) {
        fees.add(ExtraFee(label: preset.label, amount: preset.amount));
      }
    }
    final custom = int.tryParse(_customAmount.text.trim()) ?? 0;
    if (custom > 0) {
      fees.add(
        ExtraFee(
          label: _customLabel.text.trim().isEmpty
              ? 'Custom fee'
              : _customLabel.text.trim(),
          amount: custom,
        ),
      );
    }
    return fees;
  }

  Future<void> _save(WashOrder order, ShopSettings settings, bool finalize) async {
    setState(() => _saving = true);
    try {
      await context.read<OrderService>().saveFees(
            orderId: order.id,
            fees: _fees(settings),
            finalize: finalize,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            finalize ? 'Price finalized and locked.' : 'Fees saved.',
          ),
        ),
      );
      context.pop();
    } on OrderException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the fees.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsProvider>().settings;
    return StaffScaffold(
      title: 'Add extra fee',
      showBack: true,
      showNav: false,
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
          if (order.priceFinal) {
            return EmptyView(
              title: 'Price is final',
              message:
                  'The total is locked. Fees cannot be edited after finalizing.',
              icon: Icons.lock_outline,
            );
          }
          _initialize(order, settings);
          final fees = _fees(settings);
          final feesTotal = fees.fold(0, (acc, fee) => acc + fee.amount);
          final total = order.estimatedTotal + feesTotal;
          final theme = Theme.of(context);
          return ListView(
            children: [
              AppCard(
                child: Column(
                  children: [
                    KeyValueRow(
                      'Base price (estimated)',
                      formatPeso(order.estimatedTotal),
                      bold: true,
                    ),
                    KeyValueRow(
                      'Current fees',
                      formatPeso(feesTotal),
                    ),
                    const Divider(height: 20),
                    KeyValueRow('New total', formatPeso(total), bold: true),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionTitle('Fee presets'),
              const SizedBox(height: 8),
              AppCard(
                child: Column(
                  children: [
                    for (final preset in settings.extraFeePresets)
                      CheckboxListTile(
                        value: _selectedPresets.contains(preset.id),
                        onChanged: (value) => setState(() {
                          if (value ?? false) {
                            _selectedPresets.add(preset.id);
                          } else {
                            _selectedPresets.remove(preset.id);
                          }
                        }),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(preset.label),
                        secondary: Text(
                          formatPeso(preset.amount),
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                    if (settings.extraFeePresets.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'No presets set. Use a custom fee below.',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const SectionTitle('Custom fee'),
              const SizedBox(height: 8),
              AppCard(
                child: Column(
                  children: [
                    LabeledField(
                      label: 'Label',
                      child: TextFormField(
                        controller: _customLabel,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'e.g. Comforter drying',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(height: 12),
                    LabeledField(
                      label: 'Amount',
                      child: TextFormField(
                        controller: _customAmount,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        decoration: const InputDecoration(prefixText: '₱ '),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              AppPrimaryButton(
                'Save and finalize price',
                busy: _saving,
                onPressed: () => _save(order, settings, true),
              ),
              const SizedBox(height: 10),
              AppOutlinedButton(
                'Save without finalizing',
                onPressed: _saving ? null : () => _save(order, settings, false),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Finalizing locks the total. Fees cannot be edited after.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: AppColors.muted),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
