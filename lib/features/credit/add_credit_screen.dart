import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/credit_store.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/field_store.dart';

/// Form to add a credit (udhaar) entry — either money the farmer owes ("I owe")
/// or money owed to the farmer ("Owed to me").
class AddCreditScreen extends StatefulWidget {
  const AddCreditScreen({super.key});

  @override
  State<AddCreditScreen> createState() => _AddCreditScreenState();
}

class _AddCreditScreenState extends State<AddCreditScreen> {
  final _formKey = GlobalKey<FormState>();
  final _personController = TextEditingController();
  final _phoneController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  List<Map<String, dynamic>> _fields = [];
  String _fieldName = '';
  String _type = CreditStore.payable;
  DateTime _date = DateTime.now();
  DateTime? _dueDate;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadFields();
  }

  Future<void> _loadFields() async {
    final fields = await FieldStore.loadFields();
    if (!mounted) return;
    setState(() {
      _fields = fields;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _personController.dispose();
    _phoneController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool due}) async {
    final initial = due ? (_dueDate ?? DateTime.now()) : _date;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (due) {
        _dueDate = picked;
      } else {
        _date = picked;
      }
    });
  }

  Future<void> _save() async {
    final t = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;

    await CreditStore.add(
      person: _personController.text,
      phone: _phoneController.text,
      type: _type,
      amount: double.tryParse(_amountController.text.trim()) ?? 0,
      date: DateHelpers.format(_date),
      dueDate: _dueDate == null ? '' : DateHelpers.format(_dueDate!),
      fieldName: _fieldName,
      note: _noteController.text,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.t('credit_saved'))),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(t.t('add_credit')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  t.t('credit_type'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _typeTile(
                        label: t.t('credit_i_owe'),
                        icon: Icons.call_made,
                        selected: _type == CreditStore.payable,
                        color: AppTheme.red,
                        onTap: () =>
                            setState(() => _type = CreditStore.payable),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _typeTile(
                        label: t.t('credit_owed_to_me'),
                        icon: Icons.call_received,
                        selected: _type == CreditStore.receivable,
                        color: AppTheme.primary,
                        onTap: () =>
                            setState(() => _type = CreditStore.receivable),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _personController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: t.t('credit_person'),
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? t.t('credit_person')
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: t.t('credit_phone'),
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _amountController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: t.t('credit_amount'),
                    prefixText: 'Rs ',
                    prefixIcon: const Icon(Icons.payments_outlined),
                  ),
                  validator: (v) {
                    final a = double.tryParse((v ?? '').trim());
                    if (a == null || a <= 0) return t.t('credit_amount');
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _fieldName.isEmpty ? null : _fieldName,
                  decoration: InputDecoration(
                    labelText: t.t('reminder_field'),
                    prefixIcon: const Icon(Icons.grass_outlined),
                  ),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('—')),
                    ...FieldStore.uniqueFieldNames(_fields).map((name) =>
                        DropdownMenuItem(value: name, child: Text(name))),
                  ],
                  onChanged: (v) => setState(() => _fieldName = v ?? ''),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () => _pickDate(due: false),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: t.t('reminder_date'),
                          ),
                          child: Text(DateHelpers.format(_date)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: () => _pickDate(due: true),
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: t.t('credit_due_date'),
                          ),
                          child: Text(
                            _dueDate == null
                                ? t.t('no_due_date')
                                : DateHelpers.format(_dueDate!),
                          ),
                        ),
                      ),
                    ),
                  ],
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
                  child: Text(t.t('save_credit')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _typeTile({
    required String label,
    required IconData icon,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.12)
              : Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(
            color: selected ? color : AppTheme.cardBorder(context),
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon,
                size: 18,
                color: selected ? color : AppTheme.textSecondary(context)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: selected ? color : AppTheme.textPrimary(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
