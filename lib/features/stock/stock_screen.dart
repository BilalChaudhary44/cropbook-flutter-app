import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/stock_store.dart';

/// The farmer's home inventory: seed, fertilizer, pesticide, tools and stored
/// produce, with a running value and a "running low" warning.
class StockScreen extends StatefulWidget {
  const StockScreen({super.key});

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  List<StockItem> _items = [];
  double _value = 0;
  int _low = 0;
  bool _loading = true;
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await StockStore.loadItems();
    final value = await StockStore.totalValue();
    final low = (await StockStore.lowStock()).length;
    if (!mounted) return;
    setState(() {
      _items = items;
      _value = value;
      _low = low;
      _loading = false;
    });
  }

  List<StockItem> get _filtered => _filter == 'All'
      ? _items
      : _items.where((e) => e.category == _filter).toList();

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

  String _catEmoji(String c) {
    switch (c) {
      case 'Seed':
        return '🌱';
      case 'Fertilizer':
        return '🧪';
      case 'Pesticide':
        return '🐛';
      case 'Tool':
        return '🛠️';
      case 'Produce':
        return '🌾';
      default:
        return '📦';
    }
  }

  static String _qty(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(t.t('stock_title')),
      ),
      body: Column(
        children: [
          _summary(t),
          if (_items.isNotEmpty) _filters(t),
          Expanded(
            child: _filtered.isEmpty ? _empty(t) : _list(t),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await context.push('/stock/add');
          _load();
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _summary(AppStrings t) {
    return Container(
      width: double.infinity,
      color: AppTheme.primary,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('stock_value'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyHelper.formatPkr(_value),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('running_low'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        '$_low',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.amber,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        t.t('stock_items'),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters(AppStrings t) {
    final cats = <String>['All', ...StockStore.categories];
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          children: cats.map((c) {
            final selected = c == _filter;
            final label = c == 'All' ? t.t('filter_all') : _catLabel(t, c);
            return Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: selected,
                onSelected: (_) => setState(() => _filter = c),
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
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _empty(AppStrings t) {
    if (_items.isNotEmpty) {
      return Center(
        child: Text(
          t.t('no_stock'),
          style:
              TextStyle(fontSize: 14, color: AppTheme.textSecondary(context)),
        ),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inventory_2_outlined, size: 33, color: AppTheme.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            t.t('no_stock'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              t.t('no_stock_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(AppStrings t) {
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: _filtered.length,
      itemBuilder: (_, i) => _card(t, _filtered[i]),
    );
  }

  Widget _card(AppStrings t, StockItem s) {
    return GestureDetector(
      onTap: () => _openEdit(s),
      onLongPress: () => _confirmDelete(t, s),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(
            color: s.isLow ? AppTheme.amber : AppTheme.cardBorder(context),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppTheme.softAccent(context, AppTheme.lightGreen),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Center(
                child: Text(
                  _catEmoji(s.category),
                  style: const TextStyle(fontSize: 22),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          s.name,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary(context),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (s.isLow) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppTheme.amber.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(AppRadius.xl),
                          ),
                          child: Text(
                            t.t('running_low'),
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.amber,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_catLabel(t, s.category)} · '
                    '${_qty(s.quantity)} ${s.unit}',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  if (s.updatedAt.isNotEmpty)
                    Text(
                      DateHelpers.format(DateTime.parse(s.updatedAt)),
                      style: TextStyle(
                        fontSize: 11,
                        color: AppTheme.textHint(context),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyHelper.formatPkr(s.value),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _moveBtn(Icons.remove, () => _openMove(t, s, false)),
                    const SizedBox(width: 6),
                    _moveBtn(Icons.add, () => _openMove(t, s, true)),
                  ],
                ),
              ],
            ),
            PopupMenuButton<String>(
              padding: EdgeInsets.zero,
              tooltip: '',
              icon: Icon(Icons.more_vert,
                  size: 18, color: AppTheme.textSecondary(context)),
              onSelected: (v) {
                if (v == 'edit') _openEdit(s);
                if (v == 'delete') _confirmDelete(t, s);
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'edit',
                  child: Text(t.t('common_edit')),
                ),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(t.t('common_delete')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openEdit(StockItem s) async {
    await context.push('/stock/edit/${s.id}');
    _load();
  }

  Widget _moveBtn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 26,
        height: 26,
        decoration: BoxDecoration(
          color: AppTheme.softAccent(context, AppTheme.lightGreen),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: AppTheme.onSoftAccent(context)),
      ),
    );
  }

  Future<void> _openMove(AppStrings t, StockItem s, bool isIn) async {
    final controller = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isIn ? t.t('stock_in') : t.t('stock_out')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isIn ? t.t('stock_in_hint') : t.t('stock_out_hint'),
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: '${t.t('stock_qty')} (${s.unit})',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t.t('common_cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.t('common_save')),
          ),
        ],
      ),
    );

    if (result != true || !mounted) {
      controller.dispose();
      return;
    }
    final qty = double.tryParse(controller.text.trim()) ?? 0;
    controller.dispose();
    if (qty <= 0) return;

    await StockStore.move(
      s.id,
      isIn: isIn,
      quantity: qty,
      date: DateHelpers.today(),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.t('stock_moved'))),
    );
    _load();
  }

  Future<void> _confirmDelete(AppStrings t, StockItem s) async {
    final ok = await confirmDelete(
      context,
      title: t.t('delete_stock'),
      message: s.name,
    );
    if (!ok) return;
    await StockStore.deleteItem(s.id);
    _load();
  }
}

