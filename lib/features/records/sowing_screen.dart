import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/record_store.dart';

class AddSowingScreen extends StatefulWidget {
  const AddSowingScreen({super.key});

  @override
  State<AddSowingScreen> createState() => _AddSowingScreenState();
}

class _AddSowingScreenState extends State<AddSowingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _varietyController = TextEditingController();
  final _qtyController = TextEditingController();
  final _rateController = TextEditingController();
  final _treatmentController = TextEditingController();

  List<Map<String, dynamic>> _fields = [];
  String? _selectedFieldId;
  String _crop = 'Wheat';
  String _method = 'Drill';
  DateTime _date = DateTime.now();
  bool _loading = true;

  final List<String> _methods = ['Drill', 'Broadcast', 'Row', 'Bed'];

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
      _crop = fields.isNotEmpty ? (fields.first['crop'] ?? 'Wheat') : 'Wheat';
      _loading = false;
    });
  }

  @override
  void dispose() {
    _varietyController.dispose();
    _qtyController.dispose();
    _rateController.dispose();
    _treatmentController.dispose();
    super.dispose();
  }

  double get _qty => double.tryParse(_qtyController.text.trim()) ?? 0;
  double get _rate => double.tryParse(_rateController.text.trim()) ?? 0;
  double get _totalCost => _qty * _rate;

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

  Future<void> _save() async {
    if (_selectedFieldId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a field first')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final field = _fields.firstWhere((f) => f['id'] == _selectedFieldId,
        orElse: () => _fields.first);

    await RecordStore.addSowing(
      fieldId: _selectedFieldId!,
      fieldName: field['name'] ?? '',
      crop: _crop,
      variety: _varietyController.text.trim(),
      date: _dateString,
      method: _method,
      seedQty: _qty,
      rate: _rate,
      treatment: _treatmentController.text.trim(),
    );

    if (!mounted) return;
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Add sowing record'),
      ),
      body: SafeArea(
        child: _fields.isEmpty
            ? _emptyState()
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
                  decoration: const InputDecoration(
                    labelText: 'Select field',
                    prefixIcon: Icon(Icons.grass_outlined),
                  ),
                  items: _fields
                      .map((f) => DropdownMenuItem(
                    value: f['id'] as String,
                    child: Text(
                        '${f['name']} (${f['area']} ${f['unit']})'),
                  ))
                      .toList(),
                  onChanged: (v) {
                    if (v == null) return;
                    setState(() {
                      _selectedFieldId = v;
                      final f = _fields.firstWhere((x) => x['id'] == v,
                          orElse: () => _fields.first);
                      _crop = f['crop'] ?? 'Wheat';
                    });
                  },
                ),
                const SizedBox(height: 14),

                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Crop',
                    prefixIcon: Icon(Icons.eco_outlined),
                  ),
                  child: Text(_crop),
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _varietyController,
                  decoration: const InputDecoration(
                    labelText: 'Variety / seed',
                    prefixIcon: Icon(Icons.spa_outlined),
                    hintText: 'FH-142',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Enter variety'
                      : null,
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Sowing date',
                          ),
                          child: Text(_dateString),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        isExpanded: true,
                        value: _method,
                        decoration:
                        const InputDecoration(labelText: 'Method'),
                        items: _methods
                            .map((m) => DropdownMenuItem(
                          value: m,
                          child: Text(m),
                        ))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _method = v ?? 'Drill'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Seed qty (kg)',
                          hintText: '36',
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          if (n == null || n <= 0) return 'Invalid';
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _rateController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Rate / kg',
                          hintText: '950',
                        ),
                        onChanged: (_) => setState(() {}),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          if (n == null || n <= 0) return 'Invalid';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _treatmentController,
                  decoration: const InputDecoration(
                    labelText: 'Seed treatment',
                    prefixIcon: Icon(Icons.science_outlined),
                    hintText: 'Imidacloprid 5 ml/kg',
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppTheme.softAccent(context, AppTheme.lightGreen),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Total seed cost',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                      ),
                      Text(
                        'Rs ${_formatNumber(_totalCost)}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                ElevatedButton(
                  onPressed: _save,
                  child: const Text('Save record'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.grass_outlined, size: 33, color: AppTheme.primary),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Add a field first',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'You need at least one field before adding sowing records.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
            ),
          ],
        ),
      ),
    );
  }

  String _formatNumber(num n) {
    final s = n.toStringAsFixed(0);
    if (s.length <= 3) return s;
    final last3 = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final b = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) b.write(',');
      b.write(rest[i]);
    }
    return '$b,$last3';
  }
}
