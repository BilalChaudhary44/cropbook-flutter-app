import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/expense_store.dart';
import '../../core/utils/field_store.dart';
import 'expense_model.dart';
import 'expense_repository.dart';

class AddExpenseScreen extends StatefulWidget {
  final String? expenseId;
  final Expense? initialExpense;

  const AddExpenseScreen({super.key, this.expenseId, this.initialExpense});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  String _category = 'Labour';
  String _paidBy = 'Cash';
  DateTime _date = DateTime.now();

  List<Map<String, dynamic>> _fields = [];
  String? _selectedFieldName;
  bool _loading = true;
  bool _saving = false;
  Expense? _existing;

  final List<Map<String, String>> _categories = const [
    {'name': 'Seeds', 'emoji': '🌱'},
    {'name': 'Fertilizer', 'emoji': '🧪'},
    {'name': 'Labour', 'emoji': '👷'},
    {'name': 'Fuel', 'emoji': '⛽'},
    {'name': 'Machinery', 'emoji': '🚜'},
    {'name': 'Water', 'emoji': '💧'},
    {'name': 'Spray', 'emoji': '🧴'},
    {'name': 'Other', 'emoji': '📝'},
  ];

  final List<String> _paymentTypes = const ['Cash', 'Bank', 'Credit'];

  bool get _isEdit => widget.expenseId != null || widget.initialExpense != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fields = await FieldStore.loadFields();
    Expense? existing = widget.initialExpense;
    if (existing == null && widget.expenseId != null) {
      final all = await ExpenseStore.loadExpenseModels();
      for (final e in all) {
        if (e.id == widget.expenseId) {
          existing = e;
          break;
        }
      }
    }
    if (!mounted) return;
    setState(() {
      _fields = fields;
      _existing = existing;
      if (existing != null) {
        _titleController.text = existing.title;
        _amountController.text = existing.amount == existing.amount.roundToDouble()
            ? existing.amount.toStringAsFixed(0)
            : existing.amount.toStringAsFixed(2);
        _noteController.text = existing.note;
        _category = existing.category;
        _paidBy = existing.paidBy;
        _date = DateHelpers.parse(existing.date) ?? DateTime.now();
        _selectedFieldName = existing.fieldName;
      } else {
        _selectedFieldName = fields.isNotEmpty
            ? (fields.first['name'] ?? 'Field').toString()
            : null;
      }
      _loading = false;
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _date = picked);
  }

  String? _requiredText(String? value, String label,
      {int min = 2, int max = 50}) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return '$label is required';
    if (v.length < min) return '$label must be at least $min characters';
    if (v.length > max) return '$label must be at most $max characters';
    return null;
  }

  String? _amountValidator(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Amount is required';
    final n = double.tryParse(v);
    if (n == null) return 'Amount must be a valid number';
    if (n <= 0) return 'Amount must be greater than 0';
    if (n > 100000000) return 'Amount is too large';
    return null;
  }

  void _snack(String message, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? AppTheme.red : AppTheme.primary,
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedFieldName == null || _selectedFieldName!.trim().isEmpty) {
      _snack('Please select a field', error: true);
      return;
    }

    final title = _titleController.text.trim();
    try {
      final duplicate = await ExpenseStore.hasDuplicateTitle(
        title,
        excludeId: _existing?.id,
      );
      if (duplicate) {
        _snack('An expense with this title already exists', error: true);
        return;
      }
    } catch (e) {
      _snack(ExpenseRepository.messageFor(e), error: true);
      return;
    }

    setState(() => _saving = true);
    try {
      final amount = double.parse(_amountController.text.trim());
      final note = _noteController.text.trim();
      final date = DateHelpers.format(_date);

      if (_isEdit && _existing != null) {
        await ExpenseStore.updateExpense(
          id: _existing!.id,
          title: title,
          amount: amount,
          category: _category,
          fieldName: _selectedFieldName!,
          date: date,
          paidBy: _paidBy,
          note: note,
        );
        if (!mounted) return;
        _snack('Expense updated');
      } else {
        await ExpenseStore.addExpense(
          title: title,
          amount: amount,
          category: _category,
          fieldName: _selectedFieldName!,
          date: date,
          paidBy: _paidBy,
          note: note,
        );
        if (!mounted) return;
        _snack('Expense saved');
      }
      if (mounted) context.pop(true);
    } catch (e) {
      _snack(ExpenseRepository.messageFor(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _saving ? null : () => context.pop(),
        ),
        title: Text(_isEdit ? 'Edit expense' : 'Add expense'),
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
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Expense title *',
                    hintText: 'e.g. Wheat seeds purchase',
                    prefixIcon: Icon(Icons.title_outlined),
                  ),
                  validator: (v) => _requiredText(v, 'Title', min: 2, max: 50),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'Amount (Rs) *',
                    hintText: '0',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: _amountValidator,
                ),
                const SizedBox(height: AppSpacing.xl),
                Text(
                  'Category *',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 4,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.9,
                  children: _categories.map((c) {
                    final selected = c['name'] == _category;
                    return GestureDetector(
                      onTap: _saving ? null : () => setState(() => _category = c['name']!),
                      child: Container(
                        decoration: BoxDecoration(
                          color: selected ? AppTheme.primary : Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(
                            color: selected ? AppTheme.primary : AppTheme.cardBorder(context),
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(c['emoji']!, style: const TextStyle(fontSize: 22)),
                            const SizedBox(height: 4),
                            Text(
                              c['name']!,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: selected ? Colors.white : AppTheme.textPrimary(context),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppSpacing.xl),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _selectedFieldName,
                  decoration: const InputDecoration(
                    labelText: 'Field *',
                    prefixIcon: Icon(Icons.grass_outlined),
                  ),
                  items: [
                    ...FieldStore.uniqueFieldNames(_fields).map(
                      (name) => DropdownMenuItem(value: name, child: Text(name)),
                    ),
                    if (_selectedFieldName != null &&
                        !FieldStore.uniqueFieldNames(_fields).contains(_selectedFieldName))
                      DropdownMenuItem(
                        value: _selectedFieldName,
                        child: Text(_selectedFieldName!),
                      ),
                    if (_fields.isEmpty)
                      const DropdownMenuItem(
                        value: 'Unassigned',
                        child: Text('Unassigned'),
                      ),
                  ],
                  validator: (v) => (v == null || v.trim().isEmpty) ? 'Field is required' : null,
                  onChanged: _saving ? null : (v) => setState(() => _selectedFieldName = v),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _saving ? null : _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(labelText: 'Date *'),
                          child: Text(DateHelpers.format(_date)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _paidBy,
                        decoration: const InputDecoration(labelText: 'Paid by *'),
                        items: _paymentTypes
                            .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                            .toList(),
                        onChanged: _saving ? null : (v) => setState(() => _paidBy = v ?? 'Cash'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _noteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Note (optional)',
                    prefixIcon: Icon(Icons.notes_outlined),
                    hintText: 'Extra details',
                  ),
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (text.length > 120) return 'Note must be at most 120 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(_isEdit ? 'Update expense' : 'Save expense'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
