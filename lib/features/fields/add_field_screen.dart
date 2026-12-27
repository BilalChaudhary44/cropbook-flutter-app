import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/data/crop_data.dart';
import '../../core/services/cloud_image_store.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/photo_store.dart';
import '../../core/widgets/location_map.dart';

/// Adds a new field, or edits an existing one when [fieldId] is supplied.
class AddFieldScreen extends StatefulWidget {
  final String? fieldId;

  const AddFieldScreen({super.key, this.fieldId});

  @override
  State<AddFieldScreen> createState() => _AddFieldScreenState();
}

class _AddFieldScreenState extends State<AddFieldScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _areaController = TextEditingController();
  final _varietyController = TextEditingController();
  final _customCropController = TextEditingController();
  final _notesController = TextEditingController();
  final _locationController = TextEditingController();

  String _unit = 'Acres';
  String _soilType = 'Loamy';
  String _waterSource = 'Canal';
  String _status = 'Growing';
  String _selectedCrop = 'Wheat';
  String _season = 'Rabi';
  String _sowingDate = '';
  String _expectedHarvest = '';
  String _photoPath = '';
  double? _lat;
  double? _lon;

  bool _loading = true;
  bool _saving = false;

  bool get _isEdit => widget.fieldId != null;

  final List<String> _units = ['Acres', 'Kanal', 'Marla', 'Hectare'];
  final List<String> _soilTypes = ['Loamy', 'Clay', 'Sandy', 'Silty'];
  final List<String> _waterSources = ['Canal', 'Tubewell', 'Rain-fed'];
  final List<String> _seasons = ['Rabi', 'Kharif', 'Zaid'];
  final List<String> _statuses = [
    'Growing',
    'Harvest soon',
    'Harvested',
    'Fallow',
  ];

  List<String> get _crops => [
        ...CropLibrary.all.map((c) => c.name),
        'Other',
      ];

  @override
  void initState() {
    super.initState();
    _prefill();
  }

  Future<void> _prefill() async {
    if (!_isEdit) {
      setState(() => _loading = false);
      return;
    }
    final field = await FieldStore.getField(widget.fieldId!);
    if (field == null) {
      if (!mounted) return;
      setState(() => _loading = false);
      return;
    }
    final crop = (field['crop'] ?? 'Wheat').toString();
    final known = _crops.contains(crop);
    setState(() {
      _nameController.text = (field['name'] ?? '').toString();
      _locationController.text = (field['location'] ?? '').toString();
      _areaController.text = (field['area'] ?? '').toString();
      _unit = (field['unit'] ?? 'Acres').toString();
      _soilType = (field['soilType'] ?? 'Loamy').toString();
      _waterSource = (field['waterSource'] ?? 'Canal').toString();
      _status = (field['status'] ?? 'Growing').toString();
      _selectedCrop = known ? crop : 'Other';
      if (!known) _customCropController.text = crop;
      _varietyController.text = (field['variety'] ?? '').toString();
      _season = (field['season'] ?? 'Rabi').toString();
      _sowingDate = (field['sowingDate'] ?? '').toString();
      _expectedHarvest = (field['expectedHarvest'] ?? '').toString();
      _notesController.text = (field['notes'] ?? '').toString();
      _photoPath = (field['photoPath'] ?? '').toString();
      _lat = (field['latitude'] as num?)?.toDouble();
      _lon = (field['longitude'] as num?)?.toDouble();
      _loading = false;
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _varietyController.dispose();
    _customCropController.dispose();
    _notesController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool sowing}) async {
    final initial = DateHelpers.parse(sowing ? _sowingDate : _expectedHarvest) ??
        DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2018),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (sowing) {
        _sowingDate = DateHelpers.format(picked);
        // Suggest a harvest date from the crop's typical duration.
        final info = CropLibrary.byName(_finalCrop);
        if (info != null && _expectedHarvest.isEmpty) {
          _expectedHarvest = DateHelpers.format(
            picked.add(Duration(days: info.durationDays)),
          );
        }
      } else {
        _expectedHarvest = DateHelpers.format(picked);
      }
    });
  }

  String get _finalCrop => _selectedCrop == 'Other'
      ? _customCropController.text.trim()
      : _selectedCrop;

  Future<void> _pickPhoto() async {
    final path = await PhotoStore.pickAndSave(prefix: 'field');
    if (path != null && mounted) setState(() => _photoPath = path);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    final crop = _finalCrop;
    final daysTotal = CropLibrary.byName(crop)?.durationDays ?? 140;
    final elapsed = DateHelpers.daysSince(_sowingDate);
    final daysGrown =
        elapsed == null ? 0 : elapsed.clamp(0, daysTotal > 0 ? daysTotal : 0);

    final data = <String, dynamic>{
      'name': _nameController.text.trim(),
      'area': double.parse(_areaController.text.trim()),
      'unit': _unit,
      'soilType': _soilType,
      'waterSource': _waterSource,
      'crop': crop,
      'status': _status,
      'daysGrown': daysGrown,
      'daysTotal': daysTotal,
      'variety': _varietyController.text.trim(),
      'season': _season,
      'sowingDate': _sowingDate,
      'expectedHarvest': _expectedHarvest,
      'notes': _notesController.text.trim(),
      'photoPath': _photoPath,
      'location': _locationController.text.trim(),
      'latitude': _lat,
      'longitude': _lon,
    };

    if (_isEdit) {
      await FieldStore.updateField(widget.fieldId!, data);
    } else {
      await FieldStore.addField(
        name: data['name'] as String,
        area: data['area'] as double,
        unit: _unit,
        soilType: _soilType,
        waterSource: _waterSource,
        crop: crop,
        status: _status,
        daysGrown: daysGrown,
        daysTotal: daysTotal,
        location: data['location'] as String,
        variety: data['variety'] as String,
        season: _season,
        sowingDate: _sowingDate,
        expectedHarvest: _expectedHarvest,
        notes: data['notes'] as String,
        photoPath: _photoPath,
        latitude: _lat,
        longitude: _lon,
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEdit ? 'Field updated' : 'Field saved',
        ),
      ),
    );
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(_isEdit ? t.t('edit_field') : t.t('add_field')),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _label(t.t('field_photo')),
                const SizedBox(height: 8),
                _photoPicker(t),

                const SizedBox(height: AppSpacing.xl),
                TextFormField(
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: t.t('field_name'),
                    prefixIcon: const Icon(Icons.grass_outlined),
                    hintText: 'Field E',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Please enter a field name'
                      : null,
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _locationController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: t.t('field_location'),
                    prefixIcon: const Icon(Icons.location_on_outlined),
                    hintText: 'e.g. Faisalabad',
                    helperText: t.t('field_location_help'),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Enter the field location'
                      : null,
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _areaController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: t.t('area'),
                          hintText: '7.5',
                        ),
                        validator: (v) {
                          if (v == null || v.trim().isEmpty) return 'Enter area';
                          final n = double.tryParse(v.trim());
                          if (n == null || n <= 0) return 'Invalid';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _unit,
                        decoration: InputDecoration(labelText: t.t('unit')),
                        items: _units
                            .map((u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(u,
                                      style: const TextStyle(fontSize: 13)),
                                ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _unit = v ?? 'Acres'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _selectedCrop,
                  decoration: InputDecoration(
                    labelText: t.t('crop'),
                    prefixIcon: const Icon(Icons.eco_outlined),
                  ),
                  items: _crops
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _selectedCrop = v ?? 'Wheat'),
                ),
                if (_selectedCrop == 'Other') ...[
                  const SizedBox(height: AppSpacing.md),
                  TextFormField(
                    controller: _customCropController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Enter crop name',
                      prefixIcon: Icon(Icons.edit_outlined),
                      hintText: 'e.g. Millet, Fodder, Turnip…',
                    ),
                    validator: (v) {
                      if (_selectedCrop == 'Other' &&
                          (v == null || v.trim().isEmpty)) {
                        return 'Please enter the crop name';
                      }
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: 14),

                TextFormField(
                  controller: _varietyController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: t.t('variety'),
                    prefixIcon: const Icon(Icons.spa_outlined),
                    hintText: 'e.g. Akbar-19',
                  ),
                ),
                const SizedBox(height: 18),

                _label(t.t('season')),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _seasons.map((s) {
                    final selected = s == _season;
                    return ChoiceChip(
                      label: Text(s),
                      selected: selected,
                      onSelected: (_) => setState(() => _season = s),
                      selectedColor: AppTheme.primary,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : AppTheme.textPrimary(context),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 18),

                Row(
                  children: [
                    Expanded(
                      child: _dateField(
                        label: t.t('sowing_date'),
                        value: _sowingDate,
                        onTap: () => _pickDate(sowing: true),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _dateField(
                        label: t.t('expected_harvest'),
                        value: _expectedHarvest,
                        onTap: () => _pickDate(sowing: false),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                _label(t.t('status')),
                const SizedBox(height: 8),
                _chips(_statuses, _status, (s) => setState(() => _status = s)),
                const SizedBox(height: 18),

                _label(t.t('soil_type')),
                const SizedBox(height: 8),
                _chips(_soilTypes, _soilType,
                    (s) => setState(() => _soilType = s)),
                const SizedBox(height: 18),

                _label(t.t('water_source')),
                const SizedBox(height: 8),
                _chips(_waterSources, _waterSource,
                    (w) => setState(() => _waterSource = w)),
                const SizedBox(height: 18),

                _label(t.t('field_map')),
                const SizedBox(height: 8),
                FieldMapPicker(
                  lat: _lat,
                  lon: _lon,
                  onPick: (la, lo) => setState(() {
                    _lat = la;
                    _lon = lo;
                  }),
                ),
                const SizedBox(height: 18),

                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: t.t('notes_optional'),
                    prefixIcon: const Icon(Icons.notes_outlined),
                    hintText: 'Slightly salty near the road',
                  ),
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(_isEdit ? t.t('save_changes') : t.t('save_field')),
                ),
                const SizedBox(height: AppSpacing.lg),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppTheme.textPrimary(context),
        ),
      );

  Widget _chips(
    List<String> options,
    String selected,
    void Function(String) onSelect,
  ) {
    return Wrap(
      spacing: 8,
      children: options.map((s) {
        final isSel = s == selected;
        return ChoiceChip(
          label: Text(s),
          selected: isSel,
          onSelected: (_) => onSelect(s),
          selectedColor: AppTheme.primary,
          labelStyle: TextStyle(
            color: isSel ? Colors.white : AppTheme.textPrimary(context),
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        );
      }).toList(),
    );
  }

  Widget _dateField({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
        ),
        child: Text(
          value.isEmpty ? '—' : value,
          style: TextStyle(
            fontSize: 14,
            color: value.isEmpty ? AppTheme.textHint(context) : AppTheme.textPrimary(context),
          ),
        ),
      ),
    );
  }

  Widget _photoPicker(AppStrings t) {
    if (_photoPath.isEmpty) {
      return InkWell(
        onTap: _pickPhoto,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          height: 120,
          decoration: BoxDecoration(
            color: AppTheme.softAccent(context, AppTheme.lightGreen),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppTheme.cardBorder(context)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.add_a_photo_outlined,
                  color: AppTheme.primary, size: 32),
              const SizedBox(height: 6),
              Text(
                t.t('add_photo'),
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
              ),
            ],
          ),
        ),
      );
    }
    return Stack(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: Image(
            image: CloudImageStore.provider(_photoPath),
            height: 160,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 160,
              color: AppTheme.softAccent(context, AppTheme.lightGreen),
              alignment: Alignment.center,
              child: const Text('Photo not available'),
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
