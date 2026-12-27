import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/utils/record_store.dart';
import '../../core/utils/confirm.dart';

class FertilizerScreen extends StatefulWidget {
  const FertilizerScreen({super.key});

  @override
  State<FertilizerScreen> createState() => _FertilizerScreenState();
}

class _FertilizerScreenState extends State<FertilizerScreen> {
  List<Map<String, dynamic>> _records = [];
  bool _loading = true;
  String _filter = 'All';

  final List<String> _filters = ['All', 'Urea', 'DAP', 'Potash', 'Spray'];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final records = await RecordStore.loadFertilizer();
    if (!mounted) return;
    setState(() {
      _records = records.reversed.toList();
      _loading = false;
    });
  }

  List<Map<String, dynamic>> get _filtered {
    if (_filter == 'All') return _records;
    return _records
        .where((r) =>
    (r['product'] ?? '').toString().toLowerCase() ==
        _filter.toLowerCase())
        .toList();
  }

  double get _total => _records.fold(
      0.0, (sum, r) => sum + ((r['cost'] ?? 0) as num).toDouble());

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: const Text('Fertilizer records'),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            color: AppTheme.primary,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'This season total',
                          style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary(context)),
                        ),
                      ),
                      Text(
                        '${_records.length} applications',
                        style:
                        TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Rs ${_formatNumber(_total)}',
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.darkGreen,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Urea · DAP · Potash',
                    style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
                  ),
                ],
              ),
            ),
          ),
          Container(
            color: Theme.of(context).cardColor,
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
                      selectedColor: AppTheme.primary,
                      backgroundColor: Theme.of(context).cardColor,
                      side: BorderSide(
                        color: selected
                            ? AppTheme.primary
                            : AppTheme.cardBorder(context),
                      ),
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : AppTheme.textPrimary(context),
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: _filtered.isEmpty
                ? _empty()
                : ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: _filtered.length,
              itemBuilder: (_, i) => _card(_filtered[i]),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await context.push('/records/fertilizer/add');
          _load();
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _empty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.eco_outlined, size: 33, color: AppTheme.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            'No fertilizer records yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(Map<String, dynamic> r) {
    final product = r['product'] ?? '';
    final fieldName = r['fieldName'] ?? '';
    final date = r['date'] ?? '';
    final qty = r['quantity'] ?? 0;
    final cost = (r['cost'] ?? 0) as num;

    return GestureDetector(
      onLongPress: () => _delete(r),
      child: Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.softAccent(context, AppTheme.lightGreen),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Center(
              child: Icon(Icons.eco_outlined, size: 18, color: AppTheme.primary),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$fieldName · $qty bags',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                Text(
                  date,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          Text(
            'Rs ${_formatNumber(cost)}',
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.red,
            ),
          ),
        ],
      ),
      ),
    );
  }

  Future<void> _delete(Map<String, dynamic> r) async {
    final ok = await confirmDelete(
      context,
      title: 'Delete fertilizer record?',
      message: 'Remove this ${r['product']} application?',
    );
    if (!ok) return;
    final id = r['id'];
    if (id == null) return;
    await RecordStore.deleteFertilizer(id.toString());
    _load();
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
