import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/inventory.dart';
import '../../core/models/shop_settings.dart';
import '../../core/services/auth_provider.dart';
import '../../core/services/inventory_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final Stream<List<InventoryItem>> _brandsStream;
  bool _streamsReady = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_streamsReady) return;
    _streamsReady = true;
    _brandsStream = context.read<InventoryService>().watchItems();
  }

  Future<void> _openEditor({
    required String title,
    required List<Widget> children,
    required Future<void> Function() onSave,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _EditorSheetBody(
              title: title,
              onSave: onSave,
              children: children,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _editShop(ShopSettings settings) async {
    final name = TextEditingController(text: settings.shopName);
    final phone = TextEditingController(text: settings.shopPhone);
    await _openEditor(
      title: 'Shop details',
      children: [
        LabeledField(
          label: 'Shop name',
          child: TextFormField(controller: name),
        ),
        const SizedBox(height: 12),
        LabeledField(
          label: 'Shop phone (for Call shop)',
          child: TextFormField(
            controller: phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(hintText: '0917 123 4567'),
          ),
        ),
      ],
      onSave: () async {
        if (name.text.trim().isEmpty) {
          throw Exception('Enter the shop name.');
        }
        final shopPhone = phone.text.trim();
        final digits = shopPhone.replaceAll(RegExp(r'\D'), '');
        if (shopPhone.isNotEmpty && (digits.length < 7 || digits.length > 13)) {
          throw Exception('Enter a valid shop phone.');
        }
        await context.read<SettingsProvider>().save(
          settings.copyWith(
            shopName: name.text.trim(),
            shopPhone: shopPhone,
          ),
        );
      },
    );
    name.dispose();
    phone.dispose();
  }

  Future<void> _editPrices(ShopSettings settings) async {
    final load = TextEditingController(text: '${settings.pricePerLoad}');
    final maxKg = TextEditingController(text: '${settings.maxKgPerLoad}');
    final bleach = TextEditingController(text: '${settings.bleachPrice}');
    final fold = TextEditingController(text: '${settings.foldPackPrice}');
    await _openEditor(
      title: 'Service prices',
      children: [
        _NumberField(label: 'Price per load', controller: load, prefix: '₱ '),
        const SizedBox(height: 12),
        _NumberField(label: 'Max kg per load', controller: maxKg, suffix: 'kg'),
        const SizedBox(height: 12),
        _NumberField(label: 'Bleach add-on', controller: bleach, prefix: '₱ '),
        const SizedBox(height: 12),
        _NumberField(
          label: 'Fold and pack add-on',
          controller: fold,
          prefix: '₱ ',
        ),
      ],
      onSave: () async {
        final price = int.tryParse(load.text.trim());
        final max = int.tryParse(maxKg.text.trim());
        final bleachPrice = int.tryParse(bleach.text.trim());
        final foldPrice = int.tryParse(fold.text.trim());
        if (price == null || price <= 0) {
          throw Exception('Enter a valid price per load.');
        }
        if (max == null || max <= 0) {
          throw Exception('Max kg per load must be at least 1.');
        }
        if (bleachPrice == null || bleachPrice < 0) {
          throw Exception('Enter a valid bleach price.');
        }
        if (foldPrice == null || foldPrice < 0) {
          throw Exception('Enter a valid fold and pack price.');
        }
        await context.read<SettingsProvider>().save(
          settings.copyWith(
            pricePerLoad: price,
            maxKgPerLoad: max,
            bleachPrice: bleachPrice,
            foldPackPrice: foldPrice,
          ),
        );
      },
    );
    load.dispose();
    maxKg.dispose();
    bleach.dispose();
    fold.dispose();
  }

  Future<void> _editUsage(ShopSettings settings) async {
    final detergent = TextEditingController(
      text: '${settings.detergentMlPerLoad}',
    );
    final bleach = TextEditingController(text: '${settings.bleachMlPerLoad}');
    final turnaround = TextEditingController(
      text: '${settings.defaultTurnaroundHours}',
    );
    await _openEditor(
      title: 'Usage and turnaround',
      children: [
        _NumberField(
          label: 'Detergent ml per load',
          controller: detergent,
          suffix: 'ml',
        ),
        const SizedBox(height: 12),
        _NumberField(
          label: 'Bleach ml per load',
          controller: bleach,
          suffix: 'ml',
        ),
        const SizedBox(height: 12),
        _NumberField(
          label: 'Default turnaround',
          controller: turnaround,
          suffix: 'hours',
        ),
      ],
      onSave: () async {
        final detergentMl = int.tryParse(detergent.text.trim());
        final bleachMl = int.tryParse(bleach.text.trim());
        final hours = int.tryParse(turnaround.text.trim());
        if (detergentMl == null || detergentMl <= 0) {
          throw Exception('Enter a valid detergent usage.');
        }
        if (bleachMl == null || bleachMl <= 0) {
          throw Exception('Enter a valid bleach usage.');
        }
        if (hours == null || hours <= 0) {
          throw Exception('Turnaround must be at least one hour.');
        }
        final inventory = context.read<InventoryService>();
        final items = await inventory.getItems();
        if (!mounted) return;
        await context.read<SettingsProvider>().save(
          settings.copyWith(
            detergentMlPerLoad: detergentMl,
            bleachMlPerLoad: bleachMl,
            defaultTurnaroundHours: hours,
          ),
        );
        // shortcut: settings and item usage are separate documents, so a
        // failure between them can leave them out of sync; deduction falls
        // back to the item value or settings value, so orders still work.
        for (final item in items) {
          if (item.category == InventoryCategory.detergent) {
            await inventory.updateItem(item.id, usagePerLoad: detergentMl);
          } else if (item.category == InventoryCategory.bleach) {
            await inventory.updateItem(item.id, usagePerLoad: bleachMl);
          }
        }
      },
    );
    detergent.dispose();
    bleach.dispose();
    turnaround.dispose();
  }

  Future<void> _editPreset(
    ShopSettings settings,
    ExtraFeePreset? preset,
  ) async {
    final label = TextEditingController(text: preset?.label ?? '');
    final amount = TextEditingController(text: '${preset?.amount ?? 30}');
    await _openEditor(
      title: preset == null ? 'Add fee preset' : 'Edit fee preset',
      children: [
        LabeledField(
          label: 'Label',
          child: TextFormField(
            controller: label,
            textCapitalization: TextCapitalization.sentences,
          ),
        ),
        const SizedBox(height: 12),
        _NumberField(label: 'Amount', controller: amount, prefix: '₱ '),
      ],
      onSave: () async {
        final parsed = int.tryParse(amount.text.trim());
        if (label.text.trim().isEmpty) {
          throw Exception('Enter a label.');
        }
        if (parsed == null || parsed <= 0) {
          throw Exception('Enter a valid amount.');
        }
        final list = [...settings.extraFeePresets];
        if (preset == null) {
          list.add(
            ExtraFeePreset(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              label: label.text.trim(),
              amount: parsed,
            ),
          );
        } else {
          final index = list.indexWhere((item) => item.id == preset.id);
          if (index >= 0) {
            list[index] = preset.copyWith(
              label: label.text.trim(),
              amount: parsed,
            );
          }
        }
        await context.read<SettingsProvider>().save(
          settings.copyWith(extraFeePresets: list),
        );
      },
    );
    label.dispose();
    amount.dispose();
  }

  Future<void> _deletePreset(
    ShopSettings settings,
    ExtraFeePreset preset,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${preset.label}?'),
        content: const Text('This fee preset will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<SettingsProvider>().save(
      settings.copyWith(
        extraFeePresets: settings.extraFeePresets
            .where((item) => item.id != preset.id)
            .toList(),
      ),
    );
  }

  Future<void> _editBrand(InventoryItem item) async {
    final price = TextEditingController(text: '${item.unitPrice ?? 0}');
    await _openEditor(
      title: '${item.name} price',
      children: [
        _NumberField(label: 'Price per pack', controller: price, prefix: '₱ '),
      ],
      onSave: () async {
        final parsed = int.tryParse(price.text.trim());
        if (parsed == null || parsed <= 0) {
          throw Exception('Enter a valid price.');
        }
        await context.read<InventoryService>().updateItem(
          item.id,
          unitPrice: parsed,
        );
      },
    );
    price.dispose();
  }

  Future<void> _addBrand() async {
    final name = TextEditingController();
    final price = TextEditingController(text: '10');
    final initial = TextEditingController(text: '0');
    await _openEditor(
      title: 'Add softener brand',
      children: [
        LabeledField(
          label: 'Brand name',
          child: TextFormField(
            controller: name,
            textCapitalization: TextCapitalization.words,
          ),
        ),
        const SizedBox(height: 12),
        _NumberField(label: 'Price per pack', controller: price, prefix: '₱ '),
        const SizedBox(height: 12),
        _NumberField(
          label: 'Initial packs',
          controller: initial,
          suffix: 'packs',
        ),
      ],
      onSave: () async {
        final parsed = int.tryParse(price.text.trim());
        final stock = double.tryParse(initial.text.trim()) ?? 0;
        if (name.text.trim().isEmpty) {
          throw Exception('Enter the brand name.');
        }
        if (parsed == null || parsed <= 0) {
          throw Exception('Enter a valid price.');
        }
        if (stock < 0) {
          throw Exception('Initial stock cannot be negative.');
        }
        final actor = context.read<AuthProvider>().user;
        if (actor == null) return;
        await context.read<InventoryService>().createItem(
          item: InventoryItem(
            id: '',
            name: name.text.trim(),
            category: InventoryCategory.softener,
            quantity: 0,
            reorderLevel: 10,
            unitPrice: parsed,
            active: true,
          ),
          initialQuantity: stock,
          actor: actor,
        );
      },
    );
    name.dispose();
    price.dispose();
    initial.dispose();
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await context.read<AuthProvider>().signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SettingsProvider>();
    final settings = provider.settings;
    return StaffScaffold(
      title: 'Settings',
      showBack: true,
      showNav: false,
      child: provider.loading && provider.shop == null
          ? const LoadingView()
          : ListView(
              children: [
                _SettingsRow(
                  title: 'Shop name',
                  value: settings.shopPhone.isEmpty
                      ? settings.shopName
                      : '${settings.shopName}\n${settings.shopPhone}',
                  onEdit: () => _editShop(settings),
                ),
                const SizedBox(height: 12),
                _SettingsRow(
                  title: 'Service prices',
                  value:
                      '${formatPeso(settings.pricePerLoad)} per load · max ${settings.maxKgPerLoad} kg\n'
                      'Bleach ${formatPeso(settings.bleachPrice)} · Fold and pack ${formatPeso(settings.foldPackPrice)}',
                  onEdit: () => _editPrices(settings),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: SectionTitle('Softener brands'),
                          ),
                          TextButton.icon(
                            onPressed: _addBrand,
                            icon: const Icon(AppIcons.add, size: 18),
                            label: const Text('Add brand'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      StreamBuilder<List<InventoryItem>>(
                        stream: _brandsStream,
                        builder: (context, snapshot) {
                          final brands =
                              (snapshot.data ?? const <InventoryItem>[])
                                  .where(
                                    (item) =>
                                        item.category ==
                                        InventoryCategory.softener,
                                  )
                                  .toList();
                          if (brands.isEmpty) {
                            return Text(
                              'No brands yet.',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.muted),
                            );
                          }
                          return Column(
                            children: [
                              for (final brand in brands)
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        brand.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium,
                                      ),
                                    ),
                                    Text(
                                      formatPeso(brand.unitPrice ?? 0),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w500,
                                          ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      tooltip: 'Edit ${brand.name} price',
                                      onPressed: () => _editBrand(brand),
                                      icon: const Icon(AppIcons.edit, size: 18),
                                    ),
                                  ],
                                ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _SettingsRow(
                  title: 'Usage rules and turnaround',
                  value:
                      'Detergent ${formatMl(settings.detergentMlPerLoad.toDouble())} per load · '
                      'Bleach ${formatMl(settings.bleachMlPerLoad.toDouble())} per load\n'
                      'Default turnaround ${settings.defaultTurnaroundHours} hours',
                  onEdit: () => _editUsage(settings),
                ),
                const SizedBox(height: 12),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SectionTitle('Extra fee presets'),
                      const SizedBox(height: 4),
                      for (final preset in settings.extraFeePresets)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                preset.label,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                            Text(
                              formatPeso(preset.amount),
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(fontWeight: FontWeight.w500),
                            ),
                            IconButton(
                              tooltip: 'Edit preset',
                              onPressed: () => _editPreset(settings, preset),
                              icon: const Icon(AppIcons.edit, size: 18),
                            ),
                            IconButton(
                              tooltip: 'Delete preset',
                              onPressed: () => _deletePreset(settings, preset),
                              style: AppButtonStyles.destructiveIcon(),
                              icon: const Icon(AppIcons.delete, size: 18),
                            ),
                          ],
                        ),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => _editPreset(settings, null),
                          icon: const Icon(AppIcons.add, size: 18),
                          label: const Text('Add preset'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  onTap: () => context.push('/admin/staff'),
                  child: Row(
                    children: [
                      const Icon(AppIcons.badge, size: 20),
                      const SizedBox(width: 12),
                      const Expanded(child: Text('Staff accounts')),
                      const Icon(AppIcons.chevronRight, color: AppColors.muted),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                AppOutlinedButton(
                  'Log out',
                  icon: AppIcons.logout,
                  onPressed: _logout,
                ),
              ],
            ),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.title,
    required this.value,
    required this.onEdit,
  });

  final String title;
  final String value;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.muted),
                ),
              ],
            ),
          ),
          EditPencilButton(onPressed: onEdit),
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.label,
    required this.controller,
    this.prefix,
    this.suffix,
  });

  final String label;
  final TextEditingController controller;
  final String? prefix;
  final String? suffix;

  @override
  Widget build(BuildContext context) {
    return LabeledField(
      label: label,
      child: TextFormField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
        decoration: InputDecoration(prefixText: prefix, suffixText: suffix),
      ),
    );
  }
}

class _EditorSheetBody extends StatefulWidget {
  const _EditorSheetBody({
    required this.title,
    required this.children,
    required this.onSave,
  });

  final String title;
  final List<Widget> children;
  final Future<void> Function() onSave;

  @override
  State<_EditorSheetBody> createState() => _EditorSheetBodyState();
}

class _EditorSheetBodyState extends State<_EditorSheetBody> {
  bool _saving = false;
  String? _error;

  Future<void> _save() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.onSave();
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error
              .toString()
              .replaceFirst('Exception: ', '')
              .replaceFirst('Bad state: ', '');
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.title,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(AppIcons.close),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_error != null) ...[
          CalloutBox(tone: AppPillTone.warning, child: Text(_error!)),
          const SizedBox(height: 12),
        ],
        ...widget.children,
        const SizedBox(height: 20),
        AppPrimaryButton('Save', busy: _saving, onPressed: _save),
      ],
    );
  }
}
