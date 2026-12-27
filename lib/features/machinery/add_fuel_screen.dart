import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/machinery_store.dart';

/// Form to log one diesel/fuel fill for a machine.
///
/// The cost (`litres × rate`) is shown live before saving and is counted once
/// by `ExpenseStore.totalExpense()`.
class AddFuelScreen extends StatefulWidget {
  const AddFuelScreen({super.key, this.machineId});

  final String? machineId;

  @override
  State<AddFuelScreen> createState() => _AddFuelScreenState();
}

class _AddFuelScreenState extends State<AddFuelScreen> {
  final _formKey = GlobalKey<FormState>();
  final _litresController = TextEditingController(text: '10');
  final _rateController = TextEditingController();
  final _hoursController = TextEditingController();
  final _noteController = TextEditingController();

  List<MachineItem> _machines = [];
  List<Map<String, dynamic>> _fields = [];
  String _machineId = '';
  String _fieldName = '';
  DateTime _date = DateTime.now();
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _litresController.addListener(_onChanged);
    _rateController.addListener(_onChanged);
    _hoursController.addListener(_onChanged);
    _machineId = widget.machineId ?? '';
    _load();
  }

  Future<void> _load() async {
    final machines = await MachineryStore.load();
    final fields = await FieldStore.loadFields();
    if (!mounted) return;
    setState(() {
      _machines = machines;
      _fields = fields;
      if (_machineId.isEmpty && machines.isNotEmpty) {
        _machineId = machines.first.id;
      }
      _loading = false;
    });
  }

  void _onChanged() => setState(() {});

  @override
  void dispose() {
    _litresController.dispose();
    _rateController.dispose();
    _hoursController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double get _litres => double.tryParse(_litresController.text.trim()) ?? 0;
  double get _rate => double.tryParse(_rateController.text.trim()) ?? 0;
  double get _hours => double.tryParse(_hoursController.text.trim()) ?? 0;
  double get _cost => _litres * _rate;

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    final t = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_machineId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.t('no_machinery'))),
      );
      return;
    }
    if (_litres <= 0 || _rate <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.t('fuel_litres'))),
      );
      return;
    }

    await MachineryStore.addFuel(
      machineId: _machineId,
      date: DateHelpers.format(_date),
      litres: _litres,
      ratePerLitre: _rate,
      hours: _hours,
      fieldName: _fieldName,
      note: _noteController.text,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.t('fuel_saved'))),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_machines.isEmpty) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(t.t('add_fuel')),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              t.t('fuel_no_machine_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(t.t('add_fuel')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _machineId.isEmpty ? null : _machineId,
                  decoration: InputDecoration(
                    labelText: t.t('fuel_machine'),
                    prefixIcon: const Icon(Icons.agriculture_outlined),
                  ),
                  items: _machines
                      .map((m) => DropdownMenuItem(
                            value: m.id,
                            child: Text(m.name),
                          ))
                      .toList(),
                  onChanged: (v) => setState(() => _machineId = v ?? ''),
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
                        controller: _litresController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: t.t('fuel_litres'),
                          suffixText: 'L',
                        ),
                        validator: (v) {
                          final d = double.tryParse((v ?? '').trim());
                          if (d == null || d <= 0) return t.t('fuel_litres');
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _rateController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: t.t('fuel_rate'),
                          prefixText: 'Rs ',
                        ),
                        validator: (v) {
                          final r = double.tryParse((v ?? '').trim());
                          if (r == null || r <= 0) return t.t('fuel_rate');
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _hoursController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: t.t('fuel_hours'),
                    hintText: t.t('fuel_hours_hint'),
                    suffixText: t.t('machinery_hours'),
                  ),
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
                        t.t('fuel_cost'),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.onSoftAccent(context),
                        ),
                      ),
                      Text(
                        CurrencyHelper.formatPkr(_cost),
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
                  child: Text(t.t('save_fuel')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
