import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/inventory.dart';
import '../../core/models/order.dart';
import '../../core/models/shop_settings.dart';
import '../../core/services/auth_provider.dart';
import '../../core/services/inventory_service.dart';
import '../../core/services/order_service.dart';
import '../../core/services/pricing_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/utils/date_validation.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';

class NewOrderScreen extends StatefulWidget {
  const NewOrderScreen({super.key});

  @override
  State<NewOrderScreen> createState() => _NewOrderScreenState();
}

class _NewOrderScreenState extends State<NewOrderScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _weightController = TextEditingController(text: '1');
  late Stream<List<InventoryItem>> _itemsStream;
  bool _streamReady = false;
  double _weight = 1.0;
  bool _bleach = false;
  bool _foldPack = false;
  List<SoftenerLine> _softener = const [];
  DateTime? _readyAt;
  bool _creating = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streamReady) return;
    _streamReady = true;
    _itemsStream = context.read<InventoryService>().watchItems();
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _weightController.dispose();
    super.dispose();
  }

  double? _parseWeight() {
    final value = double.tryParse(_weightController.text.trim());
    if (value == null || value < 0.1 || value > 100) return null;
    return value;
  }

  void _setWeight(double value) {
    final rounded = (value * 10).round() / 10;
    final clamped = rounded.clamp(0.1, 100).toDouble();
    _weightController.text = formatWeight(clamped);
    _weightController.selection = TextSelection.collapsed(
      offset: _weightController.text.length,
    );
    setState(() => _weight = clamped);
  }

  void _onWeightChanged(String text) {
    final value = double.tryParse(text.trim());
    if (value != null && value >= 0.1 && value <= 100) {
      setState(() => _weight = value);
    }
  }

  Future<void> _pickReadyAt(DateTime initial) async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 60)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    final readyAt =
        DateTime(date.year, date.month, date.day, time.hour, time.minute);
    if (isPastPickup(readyAt)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pickup time must be in the future.')),
      );
      return;
    }
    setState(() {
      _readyAt = readyAt;
    });
  }

  Future<void> _chooseSoftener() async {
    final result = await context.push<List<SoftenerLine>>(
      '/staff/new/softener',
      extra: _softener,
    );
    if (result != null && mounted) setState(() => _softener = result);
  }

  Future<void> _create(ShopSettings settings) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final weight = _parseWeight();
    if (weight == null) return;
    _weight = weight;
    final actor = context.read<AuthProvider>().user;
    if (actor == null) return;
    setState(() => _creating = true);
    try {
      final created = await context.read<OrderService>().createOrder(
            customerName: _name.text,
            customerPhone: _phone.text,
            weightKg: _weight,
            bleach: _bleach,
            foldPack: _foldPack,
            softener: _softener,
            estimatedReadyAt: _readyAt ??
                DateTime.now()
                    .add(Duration(hours: settings.defaultTurnaroundHours)),
            settings: settings,
            actor: actor,
          );
      if (!mounted) return;
      context.pushReplacement('/staff/orders/${created.orderId}/slip');
    } on OrderException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not create the order.')),
      );
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settingsProvider = context.watch<SettingsProvider>();
    final settings = settingsProvider.settings;
    final loads = PricingService.loadsFor(_weight, settings.maxKgPerLoad);
    final price = PricingService.breakdown(
      weightKg: _weight,
      settings: settings,
      bleach: _bleach,
      foldPack: _foldPack,
      softener: _softener,
    );
    final readyAt = _readyAt ??
        DateTime.now().add(Duration(hours: settings.defaultTurnaroundHours));
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    return StaffScaffold(
      title: 'New order',
      showBack: isAdmin,
      child: settingsProvider.loading && settingsProvider.shop == null
          ? const LoadingView(message: 'Loading shop settings…')
          : settingsProvider.error != null && settingsProvider.shop == null
              ? ErrorView(
                  message: settingsProvider.error!,
                  onRetry: () => context.read<SettingsProvider>().reload(),
                )
              : Form(
                  key: _formKey,
                  child: ListView(
                    children: [
                      LabeledField(
                        label: 'Customer name',
                        child: TextFormField(
                          key: const Key('customerNameField'),
                          controller: _name,
                          textCapitalization: TextCapitalization.words,
                          decoration:
                              const InputDecoration(hintText: 'Full name'),
                          validator: (value) => (value ?? '').trim().isEmpty
                              ? 'Enter the customer name.'
                              : null,
                        ),
                      ),
                      const SizedBox(height: 16),
                      LabeledField(
                        label: 'Contact number',
                        child: TextFormField(
                          key: const Key('customerPhoneField'),
                          controller: _phone,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration:
                              const InputDecoration(hintText: '0917 123 4567'),
                          validator: (value) {
                            final digits = (value ?? '').replaceAll(
                              RegExp(r'\D'),
                              '',
                            );
                            if (digits.length < 7) {
                              return 'Enter a contact number.';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: LabeledField(
                              label: 'Weight',
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: IconButton.outlined(
                                      tooltip: 'Decrease weight',
                                      onPressed: _weight > 0.1
                                          ? () => _setWeight(_weight - 0.1)
                                          : null,
                                      icon: const Icon(
                                        Icons.remove,
                                        size: 18,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 96,
                                    child: TextFormField(
                                      key: const Key('weightField'),
                                      controller: _weightController,
                                      textAlign: TextAlign.center,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      inputFormatters: [
                                        TextInputFormatter.withFunction(
                                          (oldValue, newValue) {
                                            final text = newValue.text;
                                            if (RegExp(r'^\d{0,3}(\.\d?)?$')
                                                .hasMatch(text)) {
                                              return newValue;
                                            }
                                            return oldValue;
                                          },
                                        ),
                                      ],
                                      decoration: const InputDecoration(
                                        suffixText: 'kg',
                                        isDense: true,
                                        contentPadding: EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 12,
                                        ),
                                      ),
                                      onChanged: _onWeightChanged,
                                      validator: (value) {
                                        final weight =
                                            double.tryParse((value ?? '').trim());
                                        if (weight == null ||
                                            weight < 0.1 ||
                                            weight > 100) {
                                          return '0.1–100 kg';
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  SizedBox(
                                    width: 44,
                                    height: 44,
                                    child: IconButton.outlined(
                                      tooltip: 'Increase weight',
                                      onPressed: _weight < 100
                                          ? () => _setWeight(_weight + 0.1)
                                          : null,
                                      icon: const Icon(Icons.add, size: 18),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          AppPill(
                            formatLoads(loads),
                            tone: AppPillTone.accent,
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const SectionTitle('Services'),
                      const SizedBox(height: 8),
                      AppCard(
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Wash and dry',
                                        style: theme.textTheme.bodyLarge
                                            ?.copyWith(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      Text(
                                        '${formatPeso(settings.pricePerLoad)} per load',
                                        style: theme.textTheme.bodySmall
                                            ?.copyWith(color: AppColors.muted),
                                      ),
                                    ],
                                  ),
                                ),
                                AppPill('Included', tone: AppPillTone.success),
                              ],
                            ),
                            const Divider(height: 24),
                            InkWell(
                              onTap: _chooseSoftener,
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Fabric softener',
                                          style: theme.textTheme.bodyLarge
                                              ?.copyWith(
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        Text(
                                          _softener.isEmpty
                                              ? 'None selected'
                                              : _softener
                                                  .map((line) =>
                                                      '${line.brandName} x${line.qty}')
                                                  .join(', '),
                                          style: theme.textTheme.bodySmall
                                              ?.copyWith(
                                            color: AppColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    _softener.isEmpty
                                        ? ''
                                        : formatPeso(price.softenerPrice),
                                    style: theme.textTheme.bodyMedium
                                        ?.copyWith(fontWeight: FontWeight.w600),
                                  ),
                                  const Icon(
                                    Icons.chevron_right,
                                    color: AppColors.muted,
                                  ),
                                ],
                              ),
                            ),
                            const Divider(height: 24),
                            CheckboxListTile(
                              value: _bleach,
                              onChanged: (value) =>
                                  setState(() => _bleach = value ?? false),
                              contentPadding: EdgeInsets.zero,
                              controlAffinity:
                                  ListTileControlAffinity.leading,
                              title: const Text('Bleach'),
                              subtitle: Text(
                                '+${formatPeso(settings.bleachPrice)} per order',
                              ),
                            ),
                            CheckboxListTile(
                              value: _foldPack,
                              onChanged: (value) =>
                                  setState(() => _foldPack = value ?? false),
                              contentPadding: EdgeInsets.zero,
                              controlAffinity:
                                  ListTileControlAffinity.leading,
                              title: const Text('Fold and pack'),
                              subtitle: Text(
                                '+${formatPeso(settings.foldPackPrice)} per order',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      const SectionTitle('Supplies to deduct'),
                      const SizedBox(height: 8),
                      StreamBuilder<List<InventoryItem>>(
                        stream: _itemsStream,
                        builder: (context, snapshot) {
                          final items = snapshot.data ?? const <InventoryItem>[];
                          final detergents = items
                              .where((item) =>
                                  item.category == InventoryCategory.detergent)
                              .toList();
                          final bleachItems = items
                              .where((item) =>
                                  item.category == InventoryCategory.bleach)
                              .toList();
                          final detergent =
                              detergents.isEmpty ? null : detergents.first;
                          final bleachItem =
                              bleachItems.isEmpty ? null : bleachItems.first;
                          final detergentPerLoad = detergent?.usagePerLoad ??
                              settings.detergentMlPerLoad;
                          final bleachPerLoad = bleachItem?.usagePerLoad ??
                              settings.bleachMlPerLoad;
                          return AppCard(
                            child: Column(
                              children: [
                                KeyValueRow(
                                  'Detergent',
                                  detergent == null
                                      ? 'No item set up'
                                      : '${formatMl(detergentPerLoad.toDouble())} × $loads = ${formatMl(detergentPerLoad * loads.toDouble())}',
                                ),
                                if (_bleach)
                                  KeyValueRow(
                                    'Bleach',
                                    bleachItem == null
                                        ? 'No item set up'
                                        : '${formatMl(bleachPerLoad.toDouble())} × $loads = ${formatMl(bleachPerLoad * loads.toDouble())}',
                                  ),
                                for (final line in _softener)
                                  KeyValueRow(
                                    '${line.brandName} packs',
                                    '${line.qty} pack${line.qty == 1 ? '' : 's'}',
                                  ),
                                if (detergent == null || (_bleach && bleachItem == null))
                                  const Padding(
                                    padding: EdgeInsets.only(top: 8),
                                    child: CalloutBox(
                                      tone: AppPillTone.warning,
                                      child: Text(
                                        'A supply item is missing from inventory, so that deduction will be skipped.',
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      LabeledField(
                        label: 'Est. pickup date and time',
                        child: InkWell(
                          onTap: () => _pickReadyAt(readyAt),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            height: 48,
                            padding:
                                const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: AppColors.inputBorder),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.event_outlined, size: 18),
                                const SizedBox(width: 8),
                                Text(formatDateTime(readyAt)),
                                const Spacer(),
                                const Icon(
                                  Icons.edit_outlined,
                                  size: 16,
                                  color: AppColors.accent,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      AppCard(
                        color: AppColors.accentSoft,
                        child: Column(
                          children: [
                            KeyValueRow(
                              'Wash (${formatLoads(loads)})',
                              formatPeso(price.washPrice),
                            ),
                            KeyValueRow(
                              'Add-ons',
                              formatPeso(price.addOnsPrice),
                            ),
                            KeyValueRow(
                              'Softener',
                              formatPeso(price.softenerPrice),
                            ),
                            const Divider(height: 20),
                            KeyValueRow(
                              'Estimated total',
                              formatPeso(price.estimatedTotal),
                              bold: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      AppPrimaryButton(
                        'Create order and QR slip',
                        busy: _creating,
                        icon: Icons.qr_code_2,
                        onPressed: () => _create(settings),
                      ),
                      const SizedBox(height: 8),
                      Center(
                        child: Text(
                          'Price is an estimate until staff finalizes it.',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
