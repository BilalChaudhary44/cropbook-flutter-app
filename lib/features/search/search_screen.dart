import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/expense_store.dart';
import '../../core/utils/sale_store.dart';

/// In-app search across fields, expenses and sales. Runs entirely on local
/// data, so it works offline.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  List<Map<String, dynamic>> _fields = [];
  List<Map<String, dynamic>> _expenses = [];
  List<Map<String, dynamic>> _sales = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final fields = await FieldStore.loadFields();
    final expenses = await ExpenseStore.loadExpenses();
    final sales = await SaleStore.loadSales();
    if (!mounted) return;
    setState(() {
      _fields = fields;
      _expenses = expenses.reversed.toList();
      _sales = sales.reversed.toList();
      _loading = false;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _matches(String haystack) =>
      haystack.toLowerCase().contains(_query.toLowerCase().trim());

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    final q = _query.trim();

    final fields = q.isEmpty
        ? <Map<String, dynamic>>[]
        : _fields.where((f) {
            return _matches('${f['name'] ?? ''} ${f['crop'] ?? ''} ${f['location'] ?? ''}');
          }).toList();

    final expenses = q.isEmpty
        ? <Map<String, dynamic>>[]
        : _expenses.where((e) {
            final title = (e['title'] ?? e['note'] ?? '').toString();
            return _matches('$title ${e['category'] ?? ''} ${e['fieldName'] ?? ''} ${e['note'] ?? ''}');
          }).toList();

    final sales = q.isEmpty
        ? <Map<String, dynamic>>[]
        : _sales.where((s) {
            return _matches('${s['buyerName'] ?? ''} ${s['fieldName'] ?? ''} ${s['note'] ?? ''}');
          }).toList();

    final empty = q.isEmpty ? null : (fields.isEmpty && expenses.isEmpty && sales.isEmpty);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: TextField(
          controller: _controller,
          autofocus: true,
          style: TextStyle(color: AppTheme.textPrimary(context)),
          cursorColor: AppTheme.primary,
          decoration: InputDecoration(
            hintText: t.t('search_hint'),
            hintStyle: TextStyle(color: AppTheme.textHint(context)),
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            filled: false,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        actions: [
          if (_query.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.clear),
              onPressed: () {
                _controller.clear();
                setState(() => _query = '');
              },
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : q.isEmpty
              ? _hint(t)
              : empty == true
                  ? _noResults(t)
                  : ListView(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      children: [
                        if (fields.isNotEmpty) ...[
                          _section(t.t('fields')),
                          ...fields.map((f) => _fieldTile(f)),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (expenses.isNotEmpty) ...[
                          _section(t.t('expenses')),
                          ...expenses.take(20).map((e) => _expenseTile(e)),
                          const SizedBox(height: AppSpacing.md),
                        ],
                        if (sales.isNotEmpty) ...[
                          _section(t.t('action_sales')),
                          ...sales.take(20).map((s) => _saleTile(s)),
                        ],
                      ],
                    ),
    );
  }

  Widget _hint(AppStrings t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.search, size: 56, color: AppTheme.textHint(context)),
            const SizedBox(height: AppSpacing.md),
            Text(
              t.t('search_hint_long'),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noResults(AppStrings t) {
    return Center(
      child: Text(
        t.t('search_no_results'),
        style: TextStyle(fontSize: 14, color: AppTheme.textSecondary(context)),
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppTheme.textSecondary(context),
        ),
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.md),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
        leading: Icon(icon, color: AppTheme.primary),
        title: Text(
          title,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: AppTheme.textPrimary(context)),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
        ),
        trailing: Icon(Icons.chevron_right, color: AppTheme.textHint(context)),
      ),
    );
  }

  Widget _fieldTile(Map<String, dynamic> f) {
    final name = (f['name'] ?? 'Field').toString();
    final crop = (f['crop'] ?? '').toString();
    return _tile(
      icon: Icons.grass_outlined,
      title: name,
      subtitle: crop,
      onTap: () => context.push('/fields/${f['id']}'),
    );
  }

  Widget _expenseTile(Map<String, dynamic> e) {
    final title = (e['title'] ?? e['note'] ?? e['category'] ?? 'Expense').toString();
    final amount = ((e['amount'] ?? 0) as num).toStringAsFixed(0);
    final date = (e['date'] ?? '').toString();
    return _tile(
      icon: Icons.receipt_long_outlined,
      title: title,
      subtitle: 'Rs $amount • $date',
      onTap: () => context.push('/expenses'),
    );
  }

  Widget _saleTile(Map<String, dynamic> s) {
    final buyer = (s['buyerName'] ?? 'Sale').toString();
    final amount = ((s['netAmount'] ?? s['amount'] ?? 0) as num).toStringAsFixed(0);
    final date = (s['date'] ?? '').toString();
    return _tile(
      icon: Icons.payments_outlined,
      title: buyer,
      subtitle: 'Rs $amount • $date',
      onTap: () => context.push('/sales'),
    );
  }
}
