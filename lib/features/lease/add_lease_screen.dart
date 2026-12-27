import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/services/cloud_image_store.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/lease_store.dart';
import '../../core/utils/photo_store.dart';
import '../../core/utils/units.dart';

/// Form to add one land-lease / batai agreement.
class AddLeaseScreen extends StatefulWidget {
  const AddLeaseScreen({super.key});

  @override
  State<AddLeaseScreen> createState() => _AddLeaseScreenState();
}

class _AddLeaseScreenState extends State<AddLeaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _landlordController = TextEditingController();
  final _phoneController = TextEditingController();
  final _areaController = TextEditingController();
  final _rentController = TextEditingController();
  final _shareController = TextEditingController(text: '50');
  final _noteController = TextEditingController();

  List<Map<String, dynamic>> _fields = [];
  String _fieldName = '';
  String _type = LeaseStore.types.first;
  String _areaUnit = 'acre';
  DateTime _start = DateTime.now();
  DateTime? _end;
  String _photoPath = '';
  bool _loading = true;

  static const List<String> _areaUnits = ['acre', 'kanal', 'marla', 'hectare'];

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
    _landlordController.dispose();
    _phoneController.dispose();
    _areaController.dispose();
    _rentController.dispose();
    _shareController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  double get _area => double.tryParse(_areaController.text.trim()) ?? 0;
  double get _rent => double.tryParse(_rentController.text.trim()) ?? 0;
  double get _share => double.tryParse(_shareController.text.trim()) ?? 0;
  double get _rentPerAcre {
    final acres = Units.toAcres(_area, _areaUnit);
    if (acres <= 0 || _rent <= 0) return 0;
    return _rent / acres;
  }

  String _typeLabel(AppStrings t, String type) {
    switch (type) {
      case 'Cash rent':
        return t.t('lease_type_cash');
      case 'Batai (share)':
        return t.t('lease_type_batai');
      default:
        return t.t('lease_type_lease');
    }
  }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(2000),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _start = picked);
  }

  Future<void> _pickEnd() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _end ?? _start,
      firstDate: DateTime(2000),
      lastDate: DateTime(2040),
    );
    if (picked != null) setState(() => _end = picked);
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final path = await PhotoStore.pickAndSave(prefix: 'lease', source: source);
    if (path != null && mounted) setState(() => _photoPath = path);
  }

  Future<void> _save() async {
    final t = AppStrings.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_type != 'Batai (share)' && _rent <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(t.t('lease_rent'))),
      );
      return;
    }

    await LeaseStore.add(
      landlord: _landlordController.text,
      phone: _phoneController.text,
      fieldName: _fieldName,
      area: _area,
      areaUnit: _areaUnit,
      type: _type,
      rent: _rent,
      sharePercent: _type == 'Batai (share)' ? _share : 0,
      startDate: DateHelpers.format(_start),
      endDate: _end == null ? '' : DateHelpers.format(_end!),
      note: _noteController.text,
      photoPath: _photoPath,
    );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.t('lease_saved'))),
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
        title: Text(t.t('add_lease')),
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
                  t.t('lease_photo'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 8),
                _photoSection(t),
                const SizedBox(height: 18),
                TextFormField(
                  controller: _landlordController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: t.t('lease_landlord'),
                    hintText: t.t('lease_landlord_hint'),
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? t.t('lease_landlord')
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: t.t('lease_phone'),
                    prefixIcon: const Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  t.t('lease_type'),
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
                  children: LeaseStore.types.map((ty) {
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
                      child: TextFormField(
                        controller: _areaController,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: t.t('area'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _areaUnit,
                        decoration: InputDecoration(
                          labelText: t.t('unit'),
                        ),
                        items: _areaUnits
                            .map((u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(u),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _areaUnit = v ?? 'acre'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                if (_type == 'Batai (share)') ...[
                  TextFormField(
                    controller: _shareController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: t.t('lease_share'),
                      hintText: t.t('lease_share_hint'),
                      suffixText: '%',
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _rentController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: _type == 'Batai (share)'
                        ? t.t('lease_value')
                        : t.t('lease_rent'),
                    prefixText: 'Rs ',
                  ),
                ),
                if (_rentPerAcre > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppTheme.softAccent(context, AppTheme.lightGreen),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Text(
                      '${t.t('lease_per_acre')}: '
                      '${_rentPerAcre.toStringAsFixed(0)} Rs/ac',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onSoftAccent(context),
                      ),
                    ),
                  ),
                ],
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
                InkWell(
                  onTap: _pickStart,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: t.t('lease_start'),
                      prefixIcon: const Icon(Icons.event_outlined),
                    ),
                    child: Text(DateHelpers.format(_start)),
                  ),
                ),
                const SizedBox(height: 14),
                InkWell(
                  onTap: _pickEnd,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: t.t('lease_end'),
                      hintText: t.t('lease_end_hint'),
                      prefixIcon: const Icon(Icons.event_busy_outlined),
                    ),
                    child: Text(_end == null ? '—' : DateHelpers.format(_end!)),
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
                  child: Text(t.t('save_lease')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _photoSection(AppStrings t) {
    if (_photoPath.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _pickPhoto(ImageSource.camera),
              icon: const Icon(Icons.camera_alt_outlined),
              label: Text(t.t('take_photo')),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => _pickPhoto(ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(t.t('choose_from_gallery')),
            ),
          ),
        ],
      );
    }
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Image(
            image: CloudImageStore.provider(_photoPath),
            height: 180,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 180,
              color: AppTheme.softAccent(context, AppTheme.lightGreen),
              alignment: Alignment.center,
              child: Text(
                t.t('no_photo'),
                style: TextStyle(color: AppTheme.textSecondary(context)),
              ),
            ),
          ),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: CircleAvatar(
            radius: 18,
            backgroundColor: AppTheme.textSecondary(context),
            child: IconButton(
              iconSize: 18,
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => setState(() => _photoPath = ''),
            ),
          ),
        ),
      ],
    );
  }
}
