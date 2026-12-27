import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/stock_store.dart';

/// Add a new stock item, or edit an existing one when [itemId] is given.
class AddStockScreen extends StatefulWidget {
  final String? itemId;

  const AddStockScreen({super.key, this.itemId});

  @override
  State<AddStockScreen> createState() => _AddStockScreenState();
}

class _AddStockScreenState extends State<AddStockScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _qtyController = TextEditingController();
  final _reorderController = TextEditingController();
  final _costController = TextEditingController();
  final _noteController = TextEditingController();

  String _category = StockStore.categories.first;
  String _unit = StockStore.units.first;
  StockItem? _existing;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _costController.addListener(_onChanged);
    _qtyController.addListener(_onChanged);
    _load();
  }

  Future<void> _load() async {
    if (widget.itemId != null) {
      final items = await StockStore.loadItems();
      StockItem? match;
      for (final e in items) {
        if (e.id == widget.itemId) {
          match = e;
          break;
        }
      }
      if (match != null) {
        _existing = match;
        _nameController.text = match.name;
        _category = match.category;
        _unit = match.unit;
        _qtyController.text = _trimNum(match.quantity);
        _reorderController.text =
            match.reorderLevel == 0 ? '' : _trimNum(match.reorderLevel);
        _costController.text =
            match.costPerUnit == 0 ? '' : _trimNum(match.costPerUnit);
        _noteController.text = match.note;
      }
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  static String _trimNum(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _nameController.dispose();
    _qtyController.dispose();
    _reorderController.dispose();
    _costController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _catLabel(AppStrings t, String c) {
    switch (c) {
      case 'Seed':
        return t.t('scat_seed');
      case 'Fertilizer':
        return t.t('scat_fertilizer');
      case 'Pesticide':
        return t.t('scat_pesticide');
      case 'Tool':
        return t.t('scat_tool');
      case 'Produce':
        return t.t('scat_produce');
      default:
        return t.t('scat_other');
    }
  }

  double get _qty => double.tryParse(_qtyController.text.trim()) ?? 0;
  double get _cost => double.tryParse(_costController.text.trim()) ?? 0;
  double get _value => _qty * _cost;

  Future<void> _save() async {
    final t = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;

    final reorder = double.tryParse(_reorderController.text.trim()) ?? 0;

    if (_existing != null) {
      await StockStore.updateItem(
        _existing!.copyWith(
          name: _nameController.text.trim(),
          category: _category,
          quantity: _qty,
          unit: _unit,
          reorderLevel: reorder,
          costPerUnit: _cost,
          note: _noteController.text.trim(),
        ),
      );
    } else {
      await StockStore.addItem(
        name: _nameController.text.trim(),
        category: _category,
        quantity: _qty,
        unit: _unit,
        reorderLevel: reorder,
        costPerUnit: _cost,
        note: _noteController.text.trim(),
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.t('stock_saved'))),
    );
    context.pop();
  }

  Future<void> _delete() async {
    final item = _existing;
    if (item == null) return;
    final t = AppStrings.of(context);
    final ok = await confirmDelete(
      context,
      title: t.t('delete_stock'),
      message: item.name,
    );
    if (!ok) return;
    await StockStore.deleteItem(item.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.t('stock_deleted'))),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final editing = _existing != null;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(editing ? t.t('edit_stock') : t.t('add_stock')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: t.t('stock_name'),
                    hintText: t.t('stock_name_hint'),
                    prefixIcon: const Icon(Icons.inventory_2_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? t.t('stock_name')
                      : null,
                ),
                const SizedBox(height: AppSpacing.lg),

                Text(
                  t.t('stock_category'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: StockStore.categories.map((c) {
                    final selected = c == _category;
                    return ChoiceChip(
                      label: Text(_catLabel(t, c)),
                      selected: selected,
                      onSelected: (_) => setState(() => _category = c),
                      selectedColor: AppTheme.primary,
                      backgroundColor: Theme.of(context).cardColor,
                      side: BorderSide(
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.cardBorder(context),
                      ),
                      labelStyle: TextStyle(
                        color: selected
                            ? Colors.white
                            : AppTheme.textPrimary(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.lg),

                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _qtyController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: t.t('stock_qty'),
                        ),
                        validator: (v) {
                          final q = double.tryParse((v ?? '').trim());
                          if (q == null || q < 0) return t.t('stock_qty');
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _unit,
                        decoration: InputDecoration(
                          labelText: t.t('stock_unit'),
                        ),
                        items: StockStore.units
                            .map((u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(u),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _unit = v ?? StockStore.units.first),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _costController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: t.t('cost_per_unit'),
                    prefixText: 'Rs ',
                    prefixIcon: const Icon(Icons.payments_outlined),
                  ),
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _reorderController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: t.t('reorder_level'),
                    suffixText: _unit,
                    prefixIcon: const Icon(Icons.warning_amber_outlined),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppTheme.softAccent(context, AppTheme.lightGreen),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        t.t('stock_value'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.onSoftAccent(context),
                        ),
                      ),
                      Text(
                        CurrencyHelper.formatPkr(_value),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.onSoftAccent(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _noteController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: t.t('reminder_note'),
                    prefixIcon: const Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 22),

                ElevatedButton(
                  onPressed: _save,
                  child: Text(t.t('save_stock')),
                ),
                if (editing) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _delete,
                    icon: const Icon(Icons.delete_outline),
                    label: Text(t.t('common_delete')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.red,
                      side: const BorderSide(color: AppTheme.red),
                      padding: const EdgeInsets.symmetric(vertical: 14),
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
