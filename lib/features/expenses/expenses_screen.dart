import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/analytics_store.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/expense_store.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/income_expense_chart.dart';
import 'expense_model.dart';
import 'expense_repository.dart';

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  static const _bg = Color(0xFFF5F7F2);
  static const _forest = Color(0xFF173F35);
  static const _primary = Color(0xFF286B50);
  static const _fresh = Color(0xFF76A878);
  static const _gold = Color(0xFFD5A447);
  static const _card = Colors.white;
  static const _text = Color(0xFF1D2924);
  static const _muted = Color(0xFF78847D);

  String _filter = 'All';
  String _query = '';
  final _searchController = TextEditingController();
  late Future<_FinanceOverview> _overviewFuture;

  final List<String> _filters = const [
    'All',
    'Seeds',
    'Fertilizer',
    'Labour',
    'Fuel',
    'Machinery',
    'Water',
    'Spray',
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _overviewFuture = _loadOverview();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<_FinanceOverview> _loadOverview() async {
    final results = await Future.wait<Object?>([
      ExpenseStore.totalIncome(),
      ExpenseStore.totalExpense(),
      AnalyticsStore.monthlyTotals(months: 6),
    ]);
    return _FinanceOverview(
      income: (results[0] as num).toDouble(),
      expense: (results[1] as num).toDouble(),
      months: (results[2] as List).cast<MonthTotals>(),
    );
  }

  void _refreshOverview() {
    setState(() {
      _overviewFuture = _loadOverview();
    });
  }

  List<Expense> _applyFilters(List<Expense> items) {
    var list = items;
    if (_filter != 'All') {
      list = list.where((e) => e.category == _filter).toList();
    }
    final q = _query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list.where((e) {
        return e.title.toLowerCase().contains(q) ||
            e.note.toLowerCase().contains(q) ||
            e.fieldName.toLowerCase().contains(q) ||
            e.category.toLowerCase().contains(q);
      }).toList();
    }
    return list;
  }


  Map<String, double> _byCategory(List<Expense> items) {
    final map = <String, double>{};
    for (final e in items) {
      map[e.category] = (map[e.category] ?? 0) + e.amount;
    }
    return map;
  }

  Future<void> _openAdd() async {
    await context.push('/expenses/add');
    _refreshOverview();
  }

  Future<void> _openEdit(Expense e) async {
    await context.push('/expenses/add', extra: e);
    _refreshOverview();
  }

  Future<void> _deleteExpense(Expense e) async {
    final ok = await confirmDelete(
      context,
      title: 'Delete expense?',
      message: 'Remove "${e.title}" (${CurrencyHelper.formatPkr(e.amount)})? '
          'This cannot be undone.',
    );
    if (!ok || !mounted) return;
    try {
      await ExpenseStore.deleteExpense(e.id);
      _refreshOverview();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Expense deleted')),
      );
    } catch (err) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ExpenseRepository.messageFor(err)),
          backgroundColor: AppTheme.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(t.t('expenses'), style: const TextStyle(color: _text, fontWeight: FontWeight.w700)),
        iconTheme: const IconThemeData(color: _text),
        actions: [
          IconButton(
            onPressed: () => context.push('/budgets'),
            icon: const Icon(Icons.savings_outlined, color: _primary),
            tooltip: t.t('budgets'),
          ),
        ],
      ),
      body: StreamBuilder<List<Expense>>(
        stream: ExpenseStore.watchExpenses(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: _primary));
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xxl),
                child: Text(
                  ExpenseRepository.messageFor(snapshot.error!),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppTheme.red),
                ),
              ),
            );
          }

          final all = snapshot.data ?? const <Expense>[];
          final filtered = _applyFilters(all);
          final byCat = _byCategory(all);

          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(child: _overviewSection()),
              SliverToBoxAdapter(child: _insightSection(byCat, all.length)),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
                  child: _searchField(),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                    child: Row(
                      children: _filters.map((f) {
                        final selected = f == _filter;
                        return Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: ChoiceChip(
                            label: Text(f),
                            selected: selected,
                            onSelected: (_) => setState(() => _filter = f),
                            selectedColor: _primary,
                            backgroundColor: _card,
                            side: BorderSide(color: selected ? _primary : const Color(0xFFDDE5DB)),
                            labelStyle: TextStyle(
                              color: selected ? Colors.white : _text,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 10),
                  child: Text(
                    'Recent Transactions',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _text),
                  ),
                ),
              ),
              if (filtered.isEmpty)
                SliverFillRemaining(hasScrollBody: false, child: _empty(all.isNotEmpty))
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 96),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate((_, i) => _expenseCard(filtered[i]), childCount: filtered.length),
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _primary,
        foregroundColor: Colors.white,
        onPressed: _openAdd,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 2),
    );
  }

  Widget _overviewSection() {
    return FutureBuilder<_FinanceOverview>(
      future: _overviewFuture,
      builder: (context, snapshot) {
        final loading = snapshot.connectionState == ConnectionState.waiting;
        final data = snapshot.data;
        final income = data?.income ?? 0;
        final expense = data?.expense ?? 0;
        final profit = income - expense;
        final margin = income > 0 ? (profit / income * 100) : 0.0;
        return Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm),
          child: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [_forest, _primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [BoxShadow(color: _forest.withValues(alpha: 0.18), blurRadius: 18, offset: const Offset(0, 10))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Finance Overview', style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                    _pill(profit >= 0 ? 'Net Profit' : 'Net Loss', profit >= 0 ? _gold : const Color(0xFFF2B8A0)),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  loading ? '...' : CurrencyHelper.formatPkr(profit),
                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  loading
                      ? 'Calculating from your real records'
                      : (income > 0 ? '${margin.toStringAsFixed(0)}% margin on realized income' : 'Add sales to track profit margin'),
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  children: [
                    Expanded(child: _metricTile('Income', income, _fresh, Icons.arrow_downward_rounded, loading)),
                    const SizedBox(width: 10),
                    Expanded(child: _metricTile('Expense', expense, const Color(0xFFF0C987), Icons.arrow_upward_rounded, loading)),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),
                const Text('Income vs Expense', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(16)),
                  child: loading
                      ? const SizedBox(height: 140, child: Center(child: CircularProgressIndicator(color: Colors.white)))
                      : _trendChart(data?.months ?? const []),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _insightSection(Map<String, double> byCat, int itemCount) {
    final total = byCat.values.fold<double>(0, (s, v) => s + v);
    final top = byCat.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 4, AppSpacing.lg, 0),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: _panelDecoration(),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Expense Breakdown', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: _text)),
                  const SizedBox(height: 4),
                  Text(
                    total > 0 ? 'Where your money went' : 'Breakdown appears after you add expenses',
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                  const SizedBox(height: 12),
                  if (top.isEmpty)
                    const Text('No expense data yet', style: TextStyle(fontSize: 13, color: _muted))
                  else
                    ...top.take(4).map((e) {
                      final pct = total > 0 ? (e.value / total * 100).round() : 0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Container(width: 9, height: 9, decoration: BoxDecoration(color: _categoryColor(e.key), shape: BoxShape.circle)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(e.key, style: const TextStyle(fontSize: 12, color: _text, fontWeight: FontWeight.w500))),
                            Text('$pct%', style: const TextStyle(fontSize: 12, color: _muted, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      );
                    }),
                ],
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 96,
              height: 96,
              child: CustomPaint(
                painter: _DonutPainter(byCat, total, trackColor: const Color(0xFFE7ECE3), colors: _categoryPalette),
                child: Center(
                  child: Text('$itemCount\nitems', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: _text)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _trendChart(List<MonthTotals> months) {
    final hasData = months.any((m) => m.income > 0 || m.expense > 0);
    if (!hasData) {
      return const SizedBox(
        height: 140,
        child: Center(
          child: Text('No income/expense records in the last 6 months', textAlign: TextAlign.center, style: TextStyle(color: Colors.white70, fontSize: 12)),
        ),
      );
    }
    return Column(
      children: [
        IncomeExpenseChart(months: months, height: 130, emptyText: 'No income/expense records yet'),
        const SizedBox(height: 4),
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _Legend(color: _fresh, label: 'Income'),
            SizedBox(width: 14),
            _Legend(color: _gold, label: 'Expense'),
          ],
        ),
      ],
    );
  }

  Widget _searchField() {
    return TextField(
      controller: _searchController,
      onChanged: (v) => setState(() => _query = v),
      style: const TextStyle(color: _text),
      decoration: InputDecoration(
        hintText: 'Search by title, field, category...',
        hintStyle: const TextStyle(color: _muted),
        prefixIcon: const Icon(Icons.search, color: _muted),
        suffixIcon: _query.isEmpty
            ? null
            : IconButton(icon: const Icon(Icons.clear, color: _muted), onPressed: () { _searchController.clear(); setState(() => _query = ''); }),
        filled: true,
        fillColor: _card,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: Color(0xFFDDE5DB))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: _primary, width: 1.4)),
      ),
    );
  }

  Widget _empty(bool hasData) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: _primary.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(22)),
              child: const Icon(Icons.receipt_long_outlined, color: _primary, size: 34),
            ),
            const SizedBox(height: 14),
            Text(
              hasData ? 'No matching transactions' : 'No expenses yet',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: _text),
            ),
            const SizedBox(height: 6),
            Text(
              hasData ? 'Try a different search or category filter.' : 'Track seeds, labour, fuel and more. Tap + to add your first expense.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: _muted, height: 1.4),
            ),
          ],
        ),
      ),
    );
  }

  Widget _expenseCard(Expense e) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: _panelDecoration(radius: 18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _openEdit(e),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: _categoryColor(e.category).withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
                child: Icon(_categoryIcon(e.category), size: 22, color: _categoryColor(e.category)),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      e.title.isEmpty ? e.category : e.title,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _text),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      [if (e.fieldName.trim().isNotEmpty) e.fieldName, e.date].join(' • '),
                      style: const TextStyle(fontSize: 11, color: _muted),
                    ),
                    const SizedBox(height: 6),
                    _tag(e.category, _categoryColor(e.category)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('- ${CurrencyHelper.formatPkr(e.amount)}', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: Color(0xFFB4543C))),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _iconAction(Icons.edit_outlined, _primary, () => _openEdit(e)),
                      const SizedBox(width: 4),
                      _iconAction(Icons.delete_outline, const Color(0xFFB4543C), () => _deleteExpense(e)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricTile(String label, double value, Color accent, IconData icon, bool loading) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.white.withValues(alpha: 0.10))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            loading ? '...' : CurrencyHelper.formatPkr(value),
            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(20), border: Border.all(color: color.withValues(alpha: 0.35))),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }

  Widget _tag(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(20)),
      child: Text(label, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700)),
    );
  }

  Widget _iconAction(IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(padding: const EdgeInsets.all(6), child: Icon(icon, size: 18, color: color)),
    );
  }

  BoxDecoration _panelDecoration({double radius = 22}) {
    return BoxDecoration(
      color: _card,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0xFFE4EAE1)),
      boxShadow: [BoxShadow(color: const Color(0xFF173F35).withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0, 6))],
    );
  }

  static const List<Color> _categoryPalette = [
    _primary,
    _fresh,
    _gold,
    Color(0xFF5B8C7A),
    Color(0xFF8A7A4B),
    Color(0xFF4F7D61),
    Color(0xFFB07C4A),
    _muted,
  ];

  Color _categoryColor(String cat) {
    switch (cat) {
      case 'Seeds':
        return _categoryPalette[0];
      case 'Fertilizer':
        return _categoryPalette[1];
      case 'Labour':
        return _categoryPalette[2];
      case 'Fuel':
        return _categoryPalette[3];
      case 'Machinery':
        return _categoryPalette[4];
      case 'Water':
        return _categoryPalette[5];
      case 'Spray':
        return _categoryPalette[6];
      default:
        return _categoryPalette[7];
    }
  }

  IconData _categoryIcon(String cat) {
    switch (cat) {
      case 'Seeds':
        return Icons.eco_outlined;
      case 'Fertilizer':
        return Icons.science_outlined;
      case 'Labour':
        return Icons.people_outline;
      case 'Fuel':
        return Icons.local_gas_station_outlined;
      case 'Machinery':
        return Icons.build_outlined;
      case 'Water':
        return Icons.water_drop_outlined;
      case 'Spray':
        return Icons.local_pharmacy_outlined;
      default:
        return Icons.receipt_long_outlined;
    }
  }
}

class _FinanceOverview {
  final double income;
  final double expense;
  final List<MonthTotals> months;
  const _FinanceOverview({required this.income, required this.expense, required this.months});
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 9, height: 9, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
      const SizedBox(width: 6),
      Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w600)),
    ]);
  }
}

class _DonutPainter extends CustomPainter {
  final Map<String, double> data;
  final double total;
  final Color trackColor;
  final List<Color> colors;

  _DonutPainter(this.data, this.total, {required this.trackColor, required this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    final base = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 13;
    canvas.drawCircle(center, radius, base);
    if (total <= 0 || data.isEmpty) return;

    double startAngle = -1.5708;
    int i = 0;
    data.forEach((key, value) {
      final sweep = (value / total) * 6.2832;
      final paint = Paint()
        ..color = colors[i % colors.length]
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(Rect.fromCircle(center: center, radius: radius), startAngle, sweep - 0.04, false, paint);
      startAngle += sweep;
      i++;
    });
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) => true;
}
