import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/analytics_store.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/sale_store.dart';
import '../../core/utils/units.dart';

class AddHarvestScreen extends StatefulWidget {
  const AddHarvestScreen({super.key});

  @override
  State<AddHarvestScreen> createState() => _AddHarvestScreenState();
}

class _AddHarvestScreenState extends State<AddHarvestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _moistureController = TextEditingController();
  final _yieldController = TextEditingController();
  final _labourController = TextEditingController();

  List<Map<String, dynamic>> _fields = [];
  String? _selectedFieldId;
  String _crop = 'Wheat';
  String _unit = 'Maund';
  String _storagePlace = 'Home store';
  DateTime _date = DateTime.now();
  bool _loading = true;

  /// Past yield-per-acre (maund) for the selected crop, keyed by year.
  Map<int, double> _history = {};

  final List<String> _units = ['Maund', 'Kg', 'Ton'];
  final List<String> _storagePlaces = ['Home store', 'Market', 'Buyer'];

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
      _selectedFieldId = fields.isNotEmpty ? fields.first['id'] : null;
      _crop = fields.isNotEmpty
          ? (fields.first['crop'] ?? 'Wheat').toString()
          : 'Wheat';
      _loading = false;
    });
    if (_crop.isNotEmpty) await _loadHistory();
  }

  Future<void> _loadHistory() async {
    final history = await AnalyticsStore.yearlyYield(_crop);
    if (!mounted) return;
    setState(() => _history = history);
  }

  @override
  void dispose() {
    _moistureController.dispose();
    _yieldController.dispose();
    _labourController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _date = picked);
  }

  String get _dateString =>
      '${_date.day.toString().padLeft(2, '0')} '
          '${_monthName(_date.month)} ${_date.year}';

  String _monthName(int m) => const [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ][m - 1];

  double get _totalYield => double.tryParse(_yieldController.text.trim()) ?? 0;

  double get _fieldAcres {
    if (_selectedFieldId == null) return 0;
    final f = _fields.firstWhere((e) => e['id'] == _selectedFieldId,
        orElse: () => _fields.first);
    return Units.toAcres(
        ((f['area'] ?? 0) as num).toDouble(), (f['unit'] ?? 'Acres').toString());
  }

  double get _yieldPerAcre {
    final acres = _fieldAcres;
    if (acres <= 0) return 0;
    return _totalYield / acres;
  }

  /// Current yield converted to maund/acre so it can be compared with history.
  double get _yieldPerAcreMaund {
    final acres = _fieldAcres;
    if (acres <= 0) return 0;
    return Units.yieldToMaund(_totalYield, _unit) / acres;
  }

  /// Yield/acre for the season before the chosen year, if we have one.
  double? get _lastSeason {
    final years = _history.keys.where((y) => y < _date.year).toList()..sort();
    if (years.isEmpty) return null;
    return _history[years.last];
  }

  /// Mean yield/acre across all previously recorded seasons.
  double? get _average {
    final values = _history.values.where((v) => v > 0).toList();
    if (values.isEmpty) return null;
    return values.reduce((a, b) => a + b) / values.length;
  }

  Future<void> _save() async {
    if (_selectedFieldId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.of(context).t('add_field_first'))),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final field = _fields.firstWhere((f) => f['id'] == _selectedFieldId,
        orElse: () => _fields.first);

    await SaleStore.addHarvest(
      fieldId: _selectedFieldId!,
      fieldName: (field['name'] ?? '').toString(),
      crop: _crop,
      date: _dateString,
      moisture: double.tryParse(_moistureController.text.trim()) ?? 0,
      totalYield: _totalYield,
      unit: _unit,
      storagePlace: _storagePlace,
      labourCost: double.tryParse(_labourController.text.trim()) ?? 0,
    );

    if (!mounted) return;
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(t.t('add_harvest')),
      ),
      body: SafeArea(
        child: _fields.isEmpty
            ? Center(child: Text(t.t('add_field_first')))
            : SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _selectedFieldId,
                  decoration: InputDecoration(
                    labelText: t.t('field'),
                    prefixIcon: const Icon(Icons.grass_outlined),
                  ),
                  items: _fields
                      .map((f) => DropdownMenuItem(
                    value: f['id'] as String,
                    child: Text('${f['name']} (${f['area']} ${f['unit']})'),
                  ))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _selectedFieldId = v;
                      final f = _fields.firstWhere((x) => x['id'] == v,
                          orElse: () => _fields.first);
                      _crop = (f['crop'] ?? 'Wheat').toString();
                    });
                    _loadHistory();
                  },
                ),
                const SizedBox(height: 14),

                InputDecorator(
                  decoration: InputDecoration(
                    labelText: t.t('crop'),
                    prefixIcon: const Icon(Icons.eco_outlined),
                  ),
                  child: Text(_crop),
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: InputDecoration(labelText: t.t('harvest_date')),
                          child: Text(_dateString),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _moistureController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: t.t('harvest_moisture'),
                          hintText: '14',
                        ),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          if (n == null || n < 0 || n > 100) {
                            return t.t('invalid_number');
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextFormField(
                        controller: _yieldController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: t.t('harvest_total_yield'),
                          hintText: '240',
                        ),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          if (n == null || n <= 0) return t.t('invalid_number');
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
                            .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                            .toList(),
                        onChanged: (v) => setState(() => _unit = v ?? 'Maund'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                _yieldCard(t),
                const SizedBox(height: AppSpacing.lg),

                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _storagePlace,
                  decoration: InputDecoration(
                    labelText: t.t('harvest_storage'),
                    prefixIcon: const Icon(Icons.home_work_outlined),
                  ),
                  items: _storagePlaces
                      .map((s) => DropdownMenuItem(
                            value: s,
                            child: Text(_storageLabel(t, s)),
                          ))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _storagePlace = v ?? 'Home store'),
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _labourController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: t.t('harvest_labour'),
                    prefixIcon: const Icon(Icons.attach_money),
                    hintText: '15000',
                  ),
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: _save,
                  child: Text(t.t('save_harvest')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _storageLabel(AppStrings t, String value) {
    switch (value) {
      case 'Market':
        return t.t('storage_market');
      case 'Buyer':
        return t.t('storage_buyer');
      default:
        return t.t('storage_home');
    }
  }

  Widget _yieldCard(AppStrings t) {
    final last = _lastSeason;
    final avg = _average;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppTheme.softAccent(context, AppTheme.lightGreen),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.t('yield_per_acre'),
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
          ),
          const SizedBox(height: 4),
          Text(
            '${_yieldPerAcre.toStringAsFixed(1)} $_unit ${t.t('per_acre')}',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.primary,
            ),
          ),
          if (_yieldPerAcreMaund > 0) ...[
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1),
            const SizedBox(height: 10),
            if (last == null && avg == null)
              Text(
                t.t('no_comparison'),
                style: TextStyle(
                    fontSize: 12, color: AppTheme.textSecondary(context)),
              )
            else ...[
              if (last != null)
                _compareRow(
                  t.t('last_season'),
                  '${last.toStringAsFixed(1)} Maund${t.t('per_acre')}',
                  _yieldPerAcreMaund >= last,
                ),
              if (avg != null) ...[
                const SizedBox(height: 6),
                _compareRow(
                  t.t('your_average'),
                  '${avg.toStringAsFixed(1)} Maund${t.t('per_acre')}',
                  _yieldPerAcreMaund >= avg,
                ),
              ],
            ],
          ],
        ],
      ),
    );
  }

  Widget _compareRow(String label, String value, bool good) {
    final color = good ? AppTheme.darkGreen : AppTheme.amber;
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary(context),
          ),
        ),
        const SizedBox(width: 6),
        Icon(good ? Icons.trending_up : Icons.trending_down, size: 16, color: color),
      ],
    );
  }
}
