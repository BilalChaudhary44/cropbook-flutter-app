import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/machinery_store.dart';

/// Form to add (or edit) one machine or implement.
class AddMachineryScreen extends StatefulWidget {
  const AddMachineryScreen({super.key, this.machineId});

  final String? machineId;

  @override
  State<AddMachineryScreen> createState() => _AddMachineryScreenState();
}

class _AddMachineryScreenState extends State<AddMachineryScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _modelController = TextEditingController();
  final _yearController = TextEditingController();
  final _costController = TextEditingController();
  final _noteController = TextEditingController();

  String _type = MachineryStore.machineTypes.first;
  bool _active = true;
  bool _loading = true;
  bool get _editing => widget.machineId != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.machineId != null) {
      final machine = await MachineryStore.get(widget.machineId!);
      if (machine != null) {
        _nameController.text = machine.name;
        _type = machine.type;
        _modelController.text = machine.model;
        _yearController.text = machine.year > 0 ? '${machine.year}' : '';
        _costController.text = machine.purchaseCost > 0
            ? machine.purchaseCost.toStringAsFixed(0)
            : '';
        _active = machine.active;
        _noteController.text = machine.note;
      }
    }
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _modelController.dispose();
    _yearController.dispose();
    _costController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _typeLabel(AppStrings t, String type) {
    switch (type) {
      case 'Tractor':
        return t.t('machinery_tractor');
      case 'Trolley':
        return t.t('machinery_trolley');
      case 'Tube well':
        return t.t('machinery_tube_well');
      case 'Harvester':
        return t.t('machinery_harvester');
      case 'Plough':
        return t.t('machinery_plough');
      case 'Harrow':
        return t.t('machinery_harrow');
      case 'Cultivator':
        return t.t('machinery_cultivator');
      case 'Seeder':
        return t.t('machinery_seeder');
      case 'Rotavator':
        return t.t('machinery_rotavator');
      case 'Sprayer':
        return t.t('machinery_sprayer');
      default:
        return t.t('wt_other');
    }
  }

  Future<void> _save() async {
    final t = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;

    final year = int.tryParse(_yearController.text.trim()) ?? 0;
    final cost = double.tryParse(_costController.text.trim()) ?? 0;

    if (_editing) {
      final existing = await MachineryStore.get(widget.machineId!);
      if (existing != null) {
        await MachineryStore.update(
          existing.copyWith(
            name: _nameController.text,
            type: _type,
            model: _modelController.text,
            year: year,
            purchaseCost: cost,
            active: _active,
            note: _noteController.text,
          ),
        );
      }
    } else {
      await MachineryStore.add(
        name: _nameController.text,
        type: _type,
        model: _modelController.text,
        year: year,
        purchaseCost: cost,
        active: _active,
        note: _noteController.text,
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.t('machinery_saved'))),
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
        title: Text(_editing ? t.t('edit_machinery') : t.t('add_machinery')),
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
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: t.t('machine_name'),
                    hintText: t.t('machine_name_hint'),
                    prefixIcon: const Icon(Icons.agriculture_outlined),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? t.t('machine_name')
                      : null,
                ),
                const SizedBox(height: AppSpacing.lg),

                Text(
                  t.t('machine_type'),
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
                  children: MachineryStore.machineTypes.map((ty) {
                    final selected = ty == _type;
                    return ChoiceChip(
                      label: Text(_typeLabel(t, ty)),
                      selected: selected,
                      onSelected: (_) => setState(() => _type = ty),
                      selectedColor: AppTheme.primary,
                      backgroundColor: Theme.of(context).cardColor,
                      side: BorderSide(
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.cardBorder(context),
                      ),
                      labelStyle: TextStyle(
                        color:
                            selected ? Colors.white : AppTheme.textPrimary(context),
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
                      child: TextFormField(
                        controller: _modelController,
                        decoration: InputDecoration(
                          labelText: t.t('machine_model'),
                          hintText: t.t('machine_model_hint'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _yearController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: t.t('machine_year'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                TextFormField(
                  controller: _costController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: t.t('machine_purchase_cost'),
                    prefixText: 'Rs ',
                  ),
                ),
                const SizedBox(height: 6),

                SwitchListTile(
                  value: _active,
                  onChanged: (v) => setState(() => _active = v),
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: AppTheme.primary,
                  title: Text(
                    _active ? t.t('machine_active') : t.t('machine_inactive'),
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
                  child: Text(t.t('save_machinery')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
