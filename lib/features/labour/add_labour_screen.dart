import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/labour_store.dart';

/// Form to add one piece of hired labour.
///
/// The farmer enters the number of days and the daily wage, and the total cost
/// is shown live (`days × rate`) before saving.
class AddLabourScreen extends StatefulWidget {
  const AddLabourScreen({super.key});

  @override
  State<AddLabourScreen> createState() => _AddLabourScreenState();
}

class _AddLabourScreenState extends State<AddLabourScreen> {
  final _formKey = GlobalKey<FormState>();
  final _workerController = TextEditingController();
  final _daysController = TextEditingController(text: '1');
  final _rateController = TextEditingController();
  final _noteController = TextEditingController();

  List<Map<String, dynamic>> _fields = [];
  String _fieldName = '';
  String _workType = LabourStore.workTypes.first;
  DateTime _date = DateTime.now();
  bool _paid = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _daysController.addListener(_onChanged);
    _rateController.addListener(_onChanged);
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

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _workerController.dispose();
    _daysController.dispose();
    _rateController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double get _days => double.tryParse(_daysController.text.trim()) ?? 0;
  double get _rate => double.tryParse(_rateController.text.trim()) ?? 0;
  double get _total => _days * _rate;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _date = picked);
  }

  String _workLabel(AppStrings t, String type) {
    switch (type) {
      case 'Sowing':
        return t.t('wt_sowing');
      case 'Weeding':
        return t.t('wt_weeding');
      case 'Spraying':
        return t.t('wt_spraying');
      case 'Fertilizer':
        return t.t('wt_fertilizer');
      case 'Harvest':
        return t.t('wt_harvest');
      case 'Irrigation':
        return t.t('wt_irrigation');
      default:
        return t.t('wt_other');
    }
  }

  Future<void> _save() async {
    final t = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_days <= 0 || _rate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.t('labour_rate'))),
      );
      return;
    }

    await LabourStore.add(
      worker: _workerController.text,
      workType: _workType,
      fieldName: _fieldName,
      date: DateHelpers.format(_date),
      days: _days,
      rate: _rate,
      paid: _paid,
      note: _noteController.text,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.t('labour_saved'))),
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
        title: Text(t.t('add_labour')),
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
                  controller: _workerController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: t.t('worker'),
                    hintText: t.t('worker_hint'),
                    prefixIcon: const Icon(Icons.people_alt_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? t.t('worker') : null,
                ),
                const SizedBox(height: AppSpacing.lg),
                Text(
                  t.t('work_type'),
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
                  children: LabourStore.workTypes.map((ty) {
                    final selected = ty == _workType;
                    return ChoiceChip(
                      label: Text(_workLabel(t, ty)),
                      selected: selected,
                      onSelected: (_) => setState(() => _workType = ty),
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
                InkWell(
                  onTap: _pickDate,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: t.t('reminder_date'),
                      prefixIcon: const Icon(Icons.event_outlined),
                    ),
                    child: Text(DateHelpers.format(_date)),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _daysController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: t.t('labour_days'),
                        ),
                        validator: (v) {
                          final d = double.tryParse((v ?? '').trim());
                          if (d == null || d <= 0) return t.t('labour_days');
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _rateController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: t.t('labour_rate'),
                          prefixText: 'Rs ',
                        ),
                        validator: (v) {
                          final r = double.tryParse((v ?? '').trim());
                          if (r == null || r <= 0) return t.t('labour_rate');
                          return null;
                        },
                      ),
                    ),
                  ],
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
                        t.t('labour_total'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.onSoftAccent(context),
                        ),
                      ),
                      Text(
                        CurrencyHelper.formatPkr(_total),
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.onSoftAccent(context),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  value: _paid,
                  onChanged: (v) => setState(() => _paid = v),
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: AppTheme.primary,
                  title: Text(
                    _paid ? t.t('labour_paid') : t.t('labour_unpaid'),
                    style: TextStyle(
                      fontSize: 14,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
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
                  child: Text(t.t('save_labour')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
