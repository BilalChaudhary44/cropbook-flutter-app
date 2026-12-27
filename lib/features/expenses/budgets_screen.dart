import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/budget_store.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/expense_store.dart';

/// Monthly category budgets: a limit per spending category, with how much has
/// been spent this month and an alert when a category goes over.
class BudgetsScreen extends StatefulWidget {
  const BudgetsScreen({super.key});

  @override
  State<BudgetsScreen> createState() => _BudgetsScreenState();
}

class _BudgetsScreenState extends State<BudgetsScreen> {
  Map<String, double> _budgets = {};
  Map<String, double> _spent = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final budgets = await BudgetStore.loadCategoryBudgets();
    final expenses = await ExpenseStore.loadExpenses();
    final now = DateTime.now();
    final spent = <String, double>{};
    for (final e in expenses) {
      final d = DateHelpers.parse(e['date']);
      if (d == null || d.year != now.year || d.month != now.month) continue;
      final cat = (e['category'] ?? 'Other').toString();
      spent[cat] = (spent[cat] ?? 0) + ((e['amount'] ?? 0) as num).toDouble();
    }
    if (!mounted) return;
    setState(() {
      _budgets = budgets;
      _spent = spent;
      _loading = false;
    });
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  double get _totalBudget =>
      _budgets.values.fold(0.0, (sum, value) => sum + value);

  double get _totalSpent {
    double total = 0;
    for (final category in _budgets.keys) {
      total += _spent[category] ?? 0;
    }
    return total;
  }

  bool get _anyOver => _budgets.entries
      .any((e) => (_spent[e.key] ?? 0) > e.value);

  Future<void> _openForm({String? category}) async {
    final t = AppStrings.of(context);
    final result = await showDialog<_CategoryBudgetResult>(
      context: context,
      builder: (_) => _CategoryBudgetDialog(
        t: t,
        category: category,
        initialAmount: category == null ? 0 : (_budgets[category] ?? 0),
        canRemove: category != null && _budgets.containsKey(category),
      ),
    );
    if (result == null) return;

    if (result.removed) {
      await BudgetStore.clearCategoryBudget(category!);
      await _load();
      if (mounted) _snack(t.t('budget_cat_removed'));
      return;
    }
    await BudgetStore.setCategoryBudget(result.category, result.amount);
    await _load();
    if (mounted) _snack(t.t('budget_cat_saved'));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    final ordered = [
      ...BudgetStore.categories.where(_budgets.containsKey),
      ...BudgetStore.categories.where((c) => !_budgets.containsKey(c)),
    ];
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(t.t('budgets')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _summary(t),
                if (_anyOver) ...[
                  const SizedBox(height: AppSpacing.md),
                  _overAlert(t),
                ],
                const SizedBox(height: AppSpacing.lg),
                if (_budgets.isEmpty) _empty(t) else ...[
                  Text(
                    t.t('budget_cat_this_month'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...ordered.map((c) => _categoryCard(t, c)),
                ],
              ],
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _summary(AppStrings t) {
    final budget = _totalBudget;
    final spent = _totalSpent;
    final ratio = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final over = budget > 0 && spent > budget;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.t('budget_cat_total'),
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Rs ${_fmt(spent)} / ${_fmt(budget)}',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: over ? AppTheme.red : AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppTheme.cardBorder(context),
              valueColor: AlwaysStoppedAnimation(
                over ? AppTheme.red : AppTheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${t.t('budget_cat_this_month')} · ${t.t('budget_cat_spent')}',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _overAlert(AppStrings t) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppTheme.softAccent(context, AppTheme.red),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: AppTheme.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t.t('budget_cat_over_alert'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.red,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty(AppStrings t) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: [
          const Icon(Icons.calculate_outlined, size: 31, color: AppTheme.primary),
          const SizedBox(height: 14),
          Text(
            t.t('budget_cat_none'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.t('budget_cat_none_hint'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () => _openForm(),
            icon: const Icon(Icons.add),
            label: Text(t.t('budget_cat_add')),
          ),
        ],
      ),
    );
  }

  Widget _categoryCard(AppStrings t, String category) {
    final budget = _budgets[category] ?? 0;
    final spent = _spent[category] ?? 0;
    final ratio = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;
    final over = budget > 0 && spent > budget;
    final left = budget - spent;
    if (budget <= 0) {
      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
        child: ListTile(
          onTap: () => _openForm(category: category),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          leading: Icon(Icons.add_circle_outline,
              color: AppTheme.textSecondary(context)),
          title: Text(
            category,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary(context),
            ),
          ),
          subtitle: Text(
            'Rs ${_fmt(spent)} ${t.t('budget_cat_spent')}',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary(context),
            ),
          ),
          trailing: Icon(Icons.arrow_forward_ios,
              size: 14, color: AppTheme.textHint(context)),
        ),
      );
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: over ? AppTheme.red : AppTheme.cardBorder(context),
          width: over ? 1.3 : 1,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        category,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                    ),
                    Text(
                      'Rs ${_fmt(spent)} / ${_fmt(budget)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: over
                            ? AppTheme.red
                            : AppTheme.textPrimary(context),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 7,
                    backgroundColor: AppTheme.cardBorder(context),
                    valueColor: AlwaysStoppedAnimation(
                      over ? AppTheme.red : AppTheme.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  over
                      ? '${t.t('budget_cat_over')} · Rs ${_fmt(-left)}'
                      : '${t.t('budget_cat_left')} · Rs ${_fmt(left)}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: over ? FontWeight.w600 : FontWeight.normal,
                    color: over
                        ? AppTheme.red
                        : AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert, color: AppTheme.textSecondary(context)),
            onSelected: (value) {
              if (value == 'edit') {
                _openForm(category: category);
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                value: 'edit',
                child: Text(t.t('budget_cat_edit')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _fmt(double value) {
    final rounded = value.roundToDouble();
    if (value == rounded) {
      return rounded.toStringAsFixed(0).replaceAllMapped(
            RegExp(r'\B(?=(\d{3})+(?!\d))'),
            (m) => ',',
          );
    }
    return value.toStringAsFixed(0);
  }
}

/// Values returned by the category-budget dialog.
class _CategoryBudgetResult {
  final String category;
  final double amount;
  final bool removed;

  const _CategoryBudgetResult({
    required this.category,
    required this.amount,
    this.removed = false,
  });
}

class _CategoryBudgetDialog extends StatefulWidget {
  const _CategoryBudgetDialog({
    required this.t,
    required this.category,
    required this.initialAmount,
    required this.canRemove,
  });

  final AppStrings t;
  final String? category;
  final double initialAmount;
  final bool canRemove;

  @override
  State<_CategoryBudgetDialog> createState() => _CategoryBudgetDialogState();
}

class _CategoryBudgetDialogState extends State<_CategoryBudgetDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();

  late String _category;

  @override
  void initState() {
    super.initState();
    _category = widget.category ?? BudgetStore.categories.first;
    if (widget.initialAmount > 0) {
      _amountController.text = widget.initialAmount.roundToDouble().toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  void _save({bool removed = false}) {
    if (!removed && !(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      _CategoryBudgetResult(
        category: _category,
        amount: double.tryParse(_amountController.text.trim()) ?? 0,
        removed: removed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return AlertDialog(
      title: Text(
        widget.category == null ? t.t('budget_cat_add') : t.t('budget_cat_edit'),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              isExpanded: true,
              value: _category,
              decoration: InputDecoration(
                labelText: t.t('budget_cat_category'),
                prefixIcon: const Icon(Icons.category_outlined),
              ),
              items: BudgetStore.categories
                  .map((c) =>
                      DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: widget.category == null
                  ? (v) => setState(() => _category = v ?? _category)
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: t.t('budget_cat_amount'),
                prefixIcon: const Icon(Icons.attach_money_outlined),
                hintText: '20000',
              ),
              validator: (v) {
                final n = double.tryParse(v?.trim() ?? '');
                if (n == null || n <= 0) return t.t('budget_cat_amount_required');
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        if (widget.canRemove)
          TextButton(
            onPressed: () => _save(removed: true),
            child: Text(
              t.t('budget_cat_remove'),
              style: const TextStyle(color: AppTheme.red),
            ),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.t('common_cancel')),
        ),
        TextButton(
          onPressed: () => _save(),
          child: Text(t.t('common_save')),
        ),
      ],
    );
  }
}
