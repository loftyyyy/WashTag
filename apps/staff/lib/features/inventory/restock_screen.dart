import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/models/inventory.dart';
import '../../core/services/auth_provider.dart';
import '../../core/services/inventory_service.dart';
import '../../core/services/settings_service.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/staff_scaffold.dart';

class RestockScreen extends StatefulWidget {
  const RestockScreen({super.key});

  @override
  State<RestockScreen> createState() => _RestockScreenState();
}

class _RestockScreenState extends State<RestockScreen> {
  bool _newItem = false;
  bool _initialized = false;
  String? _selectedId;
  final _quantity = TextEditingController();
  final _note = TextEditingController();
  final _name = TextEditingController();
  final _reorder = TextEditingController(text: '10');
  final _price = TextEditingController(text: '10');
  final _usage = TextEditingController();
  late Stream<List<InventoryItem>> _itemsStream;
  InventoryCategory _category = InventoryCategory.detergent;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _itemsStream = context.read<InventoryService>().watchItems();
    final extra = GoRouterState.of(context).extra;
    if (extra is String) _selectedId = extra;
    final settings = context.read<SettingsProvider>().settings;
    _usage.text = '${settings.detergentMlPerLoad}';
  }

  @override
  void dispose() {
    _quantity.dispose();
    _note.dispose();
    _name.dispose();
    _reorder.dispose();
    _price.dispose();
    _usage.dispose();
    super.dispose();
  }

  Future<void> _saveExisting(InventoryItem item) async {
    final quantity = double.tryParse(_quantity.text.trim());
    if (quantity == null || quantity <= 0) {
      _showError('Enter the quantity added.');
      return;
    }
    final actor = context.read<AuthProvider>().user;
    if (actor == null) return;
    setState(() => _saving = true);
    try {
      await context.read<InventoryService>().restock(
        itemId: item.id,
        quantity: quantity,
        note: _note.text.trim(),
        actor: actor,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${item.name} restocked.')));
      context.pop();
    } on InventoryException catch (error) {
      _showError(error.message);
    } catch (_) {
      _showError('Could not save the restock.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveNew() async {
    final name = _name.text.trim();
    final initial = double.tryParse(_quantity.text.trim()) ?? 0;
    final reorder = double.tryParse(_reorder.text.trim()) ?? 0;
    if (name.isEmpty) {
      _showError('Enter the item name.');
      return;
    }
    if (initial < 0 || reorder < 0) {
      _showError('Quantities cannot be negative.');
      return;
    }
    final softener = _category == InventoryCategory.softener;
    final unitPrice = int.tryParse(_price.text.trim()) ?? 0;
    if (softener && unitPrice <= 0) {
      _showError('Enter the softener price per pack.');
      return;
    }
    final usage = softener ? null : int.tryParse(_usage.text.trim());
    if (!softener && (usage == null || usage <= 0)) {
      _showError('Enter the usage per load.');
      return;
    }
    final actor = context.read<AuthProvider>().user;
    if (actor == null) return;
    setState(() => _saving = true);
    try {
      await context.read<InventoryService>().createItem(
        item: InventoryItem(
          id: '',
          name: name,
          category: _category,
          quantity: 0,
          reorderLevel: reorder,
          unitPrice: softener ? unitPrice : null,
          usagePerLoad: usage,
        ),
        initialQuantity: initial,
        actor: actor,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$name added to inventory.')));
      context.pop();
    } on InventoryException catch (error) {
      _showError(error.message);
    } catch (_) {
      _showError('Could not add the item.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _retry() {
    setState(() {
      _itemsStream = context.read<InventoryService>().watchItems();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return StaffScaffold(
      title: 'Restock',
      showBack: true,
      showNav: false,
      child: StreamBuilder<List<InventoryItem>>(
        stream: _itemsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingView();
          }
          if (snapshot.hasError) {
            return ErrorView(
              message: 'Could not load inventory items.',
              onRetry: _retry,
            );
          }
          final items = snapshot.data ?? const <InventoryItem>[];
          final matches = _selectedId == null
              ? const <InventoryItem>[]
              : items.where((item) => item.id == _selectedId).toList();
          final selected = matches.isEmpty ? null : matches.first;
          return ListView(
            children: [
              Row(
                children: [
                  AppChoiceChip(
                    label: 'Existing item',
                    selected: !_newItem,
                    onSelected: (_) => setState(() => _newItem = false),
                  ),
                  const SizedBox(width: 8),
                  AppChoiceChip(
                    label: 'New item',
                    selected: _newItem,
                    onSelected: (_) => setState(() => _newItem = true),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (!_newItem) ...[
                LabeledField(
                  label: 'Item',
                  child: InputDecorator(
                    decoration: const InputDecoration(),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        value: selected?.id,
                        hint: const Text('Choose an item'),
                        items: [
                          for (final item in items)
                            DropdownMenuItem(
                              value: item.id,
                              child: Text(
                                '${item.name} (${item.quantityLabel})',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _selectedId = value),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                LabeledField(
                  label: 'Quantity added',
                  hint: selected == null
                      ? null
                      : 'Unit: ${selected.unit == 'ml' ? 'milliliters' : 'packs'}',
                  child: TextFormField(
                    controller: _quantity,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: InputDecoration(
                      hintText: selected == null ? '0' : '0',
                      suffixText: selected?.unit,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(height: 16),
                LabeledField(
                  label: 'Note (optional)',
                  child: TextFormField(
                    controller: _note,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Supplier delivery',
                    ),
                  ),
                ),
                if (selected != null) ...[
                  const SizedBox(height: 16),
                  AppCard(
                    child: Column(
                      children: [
                        KeyValueRow('Current stock', selected.quantityLabel),
                        KeyValueRow(
                          'Added',
                          selected.isSoftener
                              ? '${_quantity.text.isEmpty ? 0 : _quantity.text} packs'
                              : formatMl(double.tryParse(_quantity.text) ?? 0),
                        ),
                        const Divider(height: 20),
                        KeyValueRow(
                          'New stock',
                          selected.isSoftener
                              ? '${selected.quantity.round() + (double.tryParse(_quantity.text) ?? 0).round()} packs'
                              : formatMl(
                                  selected.quantity +
                                      (double.tryParse(_quantity.text) ?? 0),
                                ),
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                AppPrimaryButton(
                  'Save restock',
                  busy: _saving,
                  onPressed: selected == null
                      ? null
                      : () => _saveExisting(selected),
                ),
                if (items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      'No existing items. Switch to New item.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                  ),
              ] else ...[
                LabeledField(
                  label: 'Item name',
                  child: TextFormField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(hintText: 'e.g. Ariel'),
                  ),
                ),
                const SizedBox(height: 16),
                LabeledField(
                  label: 'Category',
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final category in InventoryCategory.values)
                        AppChoiceChip(
                          label: category.label,
                          selected: _category == category,
                          onSelected: (_) => setState(() {
                            _category = category;
                            _usage.text = category == InventoryCategory.bleach
                                ? '${context.read<SettingsProvider>().settings.bleachMlPerLoad}'
                                : '${context.read<SettingsProvider>().settings.detergentMlPerLoad}';
                          }),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                LabeledField(
                  label: 'Initial quantity',
                  hint:
                      'Stored as ${_category.unit == 'ml' ? 'milliliters' : 'packs'}',
                  child: TextFormField(
                    controller: _quantity,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: InputDecoration(
                      hintText: '0',
                      suffixText: _category.unit,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                LabeledField(
                  label: 'Reorder level',
                  child: TextFormField(
                    controller: _reorder,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(suffixText: _category.unit),
                  ),
                ),
                if (_category == InventoryCategory.softener) ...[
                  const SizedBox(height: 16),
                  LabeledField(
                    label: 'Price per pack',
                    child: TextFormField(
                      controller: _price,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(prefixText: '₱ '),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  LabeledField(
                    label: 'Usage per load',
                    child: TextFormField(
                      controller: _usage,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(suffixText: 'ml'),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                AppPrimaryButton(
                  'Save restock',
                  busy: _saving,
                  onPressed: _saveNew,
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
