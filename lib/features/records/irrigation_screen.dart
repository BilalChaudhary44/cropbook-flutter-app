import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/record_store.dart';

class IrrigationScreen extends StatefulWidget {
  const IrrigationScreen({super.key});

  @override
  State<IrrigationScreen> createState() => _IrrigationScreenState();
}

class _IrrigationScreenState extends State<IrrigationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _hoursController = TextEditingController();
  final _costController = TextEditingController();
  final _remarksController = TextEditingController();

  List<Map<String, dynamic>> _fields = [];
  String? _selectedFieldId;
  String _source = 'Canal';
  DateTime _date = DateTime.now();
  TimeOfDay _startTime = const TimeOfDay(hour: 18, minute: 0);
  int _irrigationNumber = 1;
  bool _loading = true;

  final List<String> _sources = ['Canal', 'Tubewell', 'Rain'];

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
    _hoursController.dispose();
    _costController.dispose();
    _remarksController.dispose();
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

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _startTime,
    );
    if (picked != null) setState(() => _startTime = picked);
  }

  String get _dateString =>
      '${_date.day.toString().padLeft(2, '0')} '
          '${_monthName(_date.month)} ${_date.year}';

  String get _timeString {
    final h = _startTime.hourOfPeriod == 0 ? 12 : _startTime.hourOfPeriod;
    final m = _startTime.minute.toString().padLeft(2, '0');
    final period = _startTime.period == DayPeriod.am ? 'AM' : 'PM';
    return '${h.toString().padLeft(2, '0')}:$m $period';
  }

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

    await RecordStore.addIrrigation(
      fieldId: _selectedFieldId!,
      fieldName: field['name'] ?? '',
      source: _source,
      date: _dateString,
      startTime: _timeString,
      hours: double.tryParse(_hoursController.text.trim()) ?? 0,
      number: _irrigationNumber,
      cost: double.tryParse(_costController.text.trim()) ?? 0,
      remarks: _remarksController.text.trim(),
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
        title: const Text('Irrigation record'),
      ),
      body: SafeArea(
        child: _fields.isEmpty
            ? const Center(child: Text('Add a field first'))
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
                    labelText: 'Field',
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

                Text(
                  'Water source',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _sources.map((s) {
                    final selected = s == _source;
                    return ChoiceChip(
                      label: Text(s),
                      selected: selected,
                      onSelected: (_) => setState(() => _source = s),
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
                      child: InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration:
                          const InputDecoration(labelText: 'Date'),
                          child: Text(_dateString),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        onTap: _pickTime,
                        child: InputDecorator(
                          decoration: const InputDecoration(
                              labelText: 'Start time'),
                          child: Text(_timeString),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _hoursController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Duration (hours)',
                          hintText: '5',
                        ),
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
                        controller: _costController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Cost (Rs)',
                          hintText: '1500',
                        ),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          if (n == null || n < 0) return 'Invalid';
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                Text(
                  'Irrigation number',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: List.generate(6, (i) {
                    final n = i + 1;
                    final selected = n == _irrigationNumber;
                    return GestureDetector(
                      onTap: () =>
                          setState(() => _irrigationNumber = n),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                          selected ? AppTheme.primary : Theme.of(context).cardColor,
                          border: Border.all(
                            color: selected
                                ? AppTheme.primary
                                : AppTheme.cardBorder(context),
                            width: 1.5,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            '$n',
                            style: TextStyle(
                              color: selected
                                  ? Colors.white
                                  : AppTheme.textPrimary(context),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: AppSpacing.lg),

                TextFormField(
                  controller: _remarksController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Remarks',
                    prefixIcon: Icon(Icons.notes_outlined),
                    hintText: 'Water reached tail end',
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
}
