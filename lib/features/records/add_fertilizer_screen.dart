import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/record_store.dart';

class AddFertilizerScreen extends StatefulWidget {
  const AddFertilizerScreen({super.key});

  @override
  State<AddFertilizerScreen> createState() => _AddFertilizerScreenState();
}

class _AddFertilizerScreenState extends State<AddFertilizerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _qtyController = TextEditingController();
  final _costController = TextEditingController();

  List<Map<String, dynamic>> _fields = [];
  String? _selectedFieldId;
  String _product = 'Urea';
  DateTime _date = DateTime.now();
  bool _loading = true;

  final List<String> _products = ['Urea', 'DAP', 'Potash', 'Spray', 'Other'];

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
      _loading = false;
    });
  }

  @override
  void dispose() {
    _qtyController.dispose();
    _costController.dispose();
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

  Future<void> _save() async {
    if (_selectedFieldId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a field first')),
      );
      return;
    }
    if (!_formKey.currentState!.validate()) return;

    final field = _fields.firstWhere((f) => f['id'] == _selectedFieldId);

    await RecordStore.addFertilizer(
      fieldId: _selectedFieldId!,
      fieldName: field['name'] ?? '',
      product: _product,
      date: _dateString,
      quantity: int.tryParse(_qtyController.text.trim()) ?? 0,
      cost: double.tryParse(_costController.text.trim()) ?? 0,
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
        title: const Text('Add fertilizer'),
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
                  onChanged: (v) =>
                      setState(() => _selectedFieldId = v),
                ),
                const SizedBox(height: 14),

                DropdownButtonFormField<String>(
                  isExpanded: true,
                  value: _product,
                  decoration: const InputDecoration(
                    labelText: 'Product',
                    prefixIcon: Icon(Icons.science_outlined),
                  ),
                  items: _products
                      .map((p) => DropdownMenuItem(
                    value: p,
                    child: Text(p),
                  ))
                      .toList(),
                  onChanged: (v) =>
                      setState(() => _product = v ?? 'Urea'),
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                            labelText: 'Date',
                          ),
                          child: Text(_dateString),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Quantity (bags)',
                          hintText: '2',
                        ),
                        validator: (v) {
                          final n = int.tryParse(v?.trim() ?? '');
                          if (n == null || n <= 0) return 'Invalid';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _costController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Total cost (Rs)',
                    prefixIcon: Icon(Icons.payments_outlined),
                    hintText: '6000',
                  ),
                  validator: (v) {
                    final n = double.tryParse(v?.trim() ?? '');
                    if (n == null || n <= 0) return 'Invalid';
                    return null;
                  },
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
            const Icon(Icons.eco_outlined, size: 33, color: AppTheme.primary),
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
              'You need at least one field before adding fertilizer records.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
            ),
          ],
        ),
      ),
    );
  }
}
