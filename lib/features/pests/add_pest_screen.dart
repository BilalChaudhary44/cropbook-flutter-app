import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/pest_store.dart';

/// Form to add one pest sighting to the diary.
class AddPestScreen extends StatefulWidget {
  const AddPestScreen({super.key});

  @override
  State<AddPestScreen> createState() => _AddPestScreenState();
}

class _AddPestScreenState extends State<AddPestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pestController = TextEditingController();
  final _productController = TextEditingController();
  final _costController = TextEditingController();
  final _noteController = TextEditingController();

  List<Map<String, dynamic>> _fields = [];
  String _fieldName = '';
  String _cropName = '';
  String _severity = PestStore.severities.first;
  String _action = PestStore.actions.first;
  DateTime _date = DateTime.now();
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
    _pestController.dispose();
    _productController.dispose();
    _costController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double get _cost => double.tryParse(_costController.text.trim()) ?? 0;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _date = picked);
  }

  String _severityLabel(AppStrings t, String severity) {
    switch (severity) {
      case 'Low':
        return t.t('pest_low');
      case 'Medium':
        return t.t('pest_medium');
      case 'High':
        return t.t('pest_high');
      default:
        return severity;
    }
  }

  String _actionLabel(AppStrings t, String action) {
    switch (action) {
      case 'Spray':
        return t.t('pest_action_spray');
      case 'Cultural':
        return t.t('pest_action_cultural');
      case 'Biological':
        return t.t('pest_action_biological');
      case 'Monitoring':
        return t.t('pest_action_monitoring');
      default:
        return t.t('wt_other');
    }
  }

  Future<void> _save() async {
    final t = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;

    await PestStore.add(
      fieldName: _fieldName,
      cropName: _cropName,
      pestName: _pestController.text,
      severity: _severity,
      action: _action,
      product: _productController.text,
      date: DateHelpers.format(_date),
      cost: _cost,
      note: _noteController.text,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.t('pest_saved'))),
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
        title: Text(t.t('add_pest')),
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
                  controller: _pestController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: t.t('pest_name'),
                    hintText: t.t('pest_name_hint'),
                    prefixIcon: const Icon(Icons.bug_report_outlined),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? t.t('pest_name') : null,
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
                  onChanged: (v) => setState(() {
                    _fieldName = v ?? '';
                    final match = _fields.where(
                      (f) => (f['name'] ?? '').toString() == _fieldName,
                    );
                    _cropName = match.isEmpty
                        ? ''
                        : (match.first['crop'] ?? '').toString();
                  }),
                ),
                const SizedBox(height: 14),
                Text(
                  t.t('pest_severity'),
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
                  children: PestStore.severities.map((s) {
                    final selected = s == _severity;
                    return ChoiceChip(
                      label: Text(_severityLabel(t, s)),
                      selected: selected,
                      onSelected: (_) => setState(() => _severity = s),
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
                const SizedBox(height: 14),
                Text(
                  t.t('pest_action'),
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
                  children: PestStore.actions.map((a) {
                    final selected = a == _action;
                    return ChoiceChip(
                      label: Text(_actionLabel(t, a)),
                      selected: selected,
                      onSelected: (_) => setState(() => _action = a),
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
                const SizedBox(height: 14),
                TextFormField(
                  controller: _productController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: t.t('pest_product'),
                    hintText: t.t('pest_product_hint'),
                    prefixIcon: const Icon(Icons.science_outlined),
                  ),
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
                TextFormField(
                  controller: _costController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: t.t('pest_cost'),
                    hintText: t.t('pest_cost_hint'),
                    prefixText: 'Rs ',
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
                  child: Text(t.t('save_pest')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
