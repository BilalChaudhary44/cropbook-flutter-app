import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/sale_store.dart';

class AddSaleScreen extends StatefulWidget {
  const AddSaleScreen({super.key});

  @override
  State<AddSaleScreen> createState() => _AddSaleScreenState();
}

class _AddSaleScreenState extends State<AddSaleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _buyerController = TextEditingController();
  final _qtyController = TextEditingController();
  final _rateController = TextEditingController();
  final _commissionController = TextEditingController(text: '1');
  final _receivedController = TextEditingController();
  final _noteController = TextEditingController();

  List<Map<String, dynamic>> _fields = [];
  String? _selectedFieldId;
  DateTime _date = DateTime.now();
  String _status = 'Paid';
  bool _loading = true;

  final List<String> _statuses = ['Paid', 'Partial', 'Pending'];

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
      _selectedFieldId =
          fields.isNotEmpty ? fields.first['id']?.toString() : null;
      _loading = false;
    });
  }

  String _fieldNameFor(String? id) {
    if (id == null) return 'Unassigned';
    final f = _fields.firstWhere(
      (e) => e['id'].toString() == id,
      orElse: () => <String, dynamic>{},
    );
    return (f['name'] ?? 'Unassigned').toString();
  }

  @override
  void dispose() {
    _buyerController.dispose();
    _qtyController.dispose();
    _rateController.dispose();
    _commissionController.dispose();
    _receivedController.dispose();
    _noteController.dispose();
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

  double get _qty => double.tryParse(_qtyController.text.trim()) ?? 0;
  double get _rate => double.tryParse(_rateController.text.trim()) ?? 0;
  double get _gross => _qty * _rate;
  double get _commissionPct =>
      double.tryParse(_commissionController.text.trim()) ?? 0;
  double get _commission => _gross * (_commissionPct / 100);
  double get _net => _gross - _commission;

  String _statusLabel(AppStrings t, String status) {
    switch (status) {
      case 'Paid':
        return t.t('status_paid');
      case 'Partial':
        return t.t('status_partial');
      default:
        return t.t('status_pending');
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final received = _status == 'Paid'
        ? _net
        : (_status == 'Pending'
            ? 0.0
            : (double.tryParse(_receivedController.text.trim()) ?? 0.0));

    await SaleStore.addSale(
      fieldName: _fieldNameFor(_selectedFieldId),
      buyer: _buyerController.text.trim(),
      quantity: _qty,
      rate: _rate,
      date: _dateString,
      commissionPercent: _commissionPct,
      status: _status,
      note: _noteController.text.trim(),
      receivedAmount: received,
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
        title: Text(t.t('add_sale')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_fields.isNotEmpty)
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    value: _selectedFieldId,
                    decoration: InputDecoration(
                      labelText: t.t('field_harvest'),
                      prefixIcon: const Icon(Icons.grass_outlined),
                    ),
                    items: _fields
                        .map((f) => DropdownMenuItem(
                              value: f['id'].toString(),
                              child: Text((f['name'] ?? 'Field').toString()),
                            ))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedFieldId = v),
                  ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _buyerController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: t.t('buyer'),
                    prefixIcon: const Icon(Icons.storefront_outlined),
                    hintText: t.t('buyer_hint'),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? t.t('enter_buyer') : null,
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _qtyController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: t.t('quantity'),
                          hintText: '80',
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
                      child: TextFormField(
                        controller: _rateController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: t.t('rate_per_maund'),
                          hintText: '3000',
                        ),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          if (n == null || n <= 0) return t.t('invalid_number');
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
                      child: InkWell(
                        onTap: _pickDate,
                        child: InputDecorator(
                          decoration: InputDecoration(labelText: t.t('sale_date')),
                          child: Text(_dateString),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        controller: _commissionController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: t.t('commission_pct'),
                          hintText: '1',
                        ),
                        validator: (v) {
                          final n = double.tryParse(v?.trim() ?? '');
                          if (n == null || n < 0 || n > 100) {
                            return t.t('percent_range');
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),

                // Summary card
                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppTheme.softAccent(context, AppTheme.lightGreen),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    children: [
                      _summaryRow(
                        t.t('gross_amount'),
                        CurrencyHelper.formatPkr(_gross),
                        AppTheme.textPrimary(context),
                      ),
                      const SizedBox(height: 6),
                      _summaryRow(
                        '${t.t('commission')} ($_commissionPct%)',
                        '- ${CurrencyHelper.formatPkr(_commission)}',
                        AppTheme.red,
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(height: 1),
                      ),
                      _summaryRow(
                        t.t('net_amount'),
                        CurrencyHelper.formatPkr(_net),
                        AppTheme.primary,
                        bold: true,
                        size: 18,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                Text(
                  t.t('payment_status'),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: _statuses.map((s) {
                    final selected = s == _status;
                    return ChoiceChip(
                      label: Text(_statusLabel(t, s)),
                      selected: selected,
                      onSelected: (_) => setState(() => _status = s),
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

                if (_status == 'Partial') ...[
                  const SizedBox(height: AppSpacing.lg),
                  TextFormField(
                    controller: _receivedController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: t.t('amount_received'),
                      prefixIcon: const Icon(Icons.payments_outlined),
                      helperText: _net > 0
                          ? '${t.t('remaining')}: '
                              '${CurrencyHelper.formatPkr(_net - (double.tryParse(_receivedController.text.trim()) ?? 0))}'
                          : null,
                    ),
                    validator: (v) {
                      final n = double.tryParse(v?.trim() ?? '0') ?? 0;
                      if (n < 0 || n > _net) return t.t('invalid_number');
                      return null;
                    },
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),

                TextFormField(
                  controller: _noteController,
                  maxLines: 2,
                  decoration: InputDecoration(
                    labelText: t.t('sale_note'),
                    prefixIcon: const Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 24),

                ElevatedButton(
                  onPressed: _save,
                  child: Text(t.t('save_sale')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(
    String label,
    String value,
    Color color, {
    bool bold = false,
    double size = 14,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style:
                TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          value,
          style: TextStyle(
            fontSize: size,
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
