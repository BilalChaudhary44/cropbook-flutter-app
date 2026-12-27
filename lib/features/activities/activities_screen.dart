import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/record_store.dart';

/// The farm diary: every sowing, fertilizer and irrigation record in one
/// timeline, so the farmer can see the whole season in one place.
class ActivitiesScreen extends StatefulWidget {
  const ActivitiesScreen({super.key});

  @override
  State<ActivitiesScreen> createState() => _ActivitiesScreenState();
}

class _ActivitiesScreenState extends State<ActivitiesScreen> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final sowing = await RecordStore.loadSowing();
    final fertilizer = await RecordStore.loadFertilizer();
    final irrigation = await RecordStore.loadIrrigation();

    final rows = <Map<String, dynamic>>[
      for (final r in sowing)
        {
          'kind': 'sowing',
          'icon': Icons.agriculture_outlined,
          'title': 'Sowing · ${r['crop'] ?? ''} ${r['variety'] ?? ''}'.trim(),
          'field': (r['fieldName'] ?? '').toString(),
          'date': (r['date'] ?? '').toString(),
          'cost': ((r['cost'] ?? 0) as num).toDouble(),
          'id': r['id'],
        },
      for (final r in fertilizer)
        {
          'kind': 'fertilizer',
          'icon': Icons.science_outlined,
          'title': 'Fertilizer · ${r['product'] ?? ''}',
          'field': (r['fieldName'] ?? '').toString(),
          'date': (r['date'] ?? '').toString(),
          'cost': ((r['cost'] ?? 0) as num).toDouble(),
          'id': r['id'],
        },
      for (int i = 0; i < irrigation.length; i++)
        {
          'kind': 'irrigation',
          'icon': Icons.water_drop_outlined,
          'title':
              'Irrigation #${irrigation[i]['number'] ?? i + 1} · ${irrigation[i]['source'] ?? ''}',
          'field': (irrigation[i]['fieldName'] ?? '').toString(),
          'date': (irrigation[i]['date'] ?? '').toString(),
          'cost': ((irrigation[i]['cost'] ?? 0) as num).toDouble(),
          'id': irrigation[i]['id'],
        },
    ]..sort((a, b) {
        final da = DateHelpers.parse(a['date']) ?? DateTime(2000);
        final db = DateHelpers.parse(b['date']) ?? DateTime(2000);
        return db.compareTo(da);
      });

    if (!mounted) return;
    setState(() {
      _rows = rows;
      _loading = false;
    });
  }

  List<Map<String, dynamic>> get _filtered {
    if (_filter == 'all') return _rows;
    return _rows.where((r) => r['kind'] == _filter).toList();
  }

  double get _total => _rows.fold(
      0.0, (sum, r) => sum + (r['cost'] as double));

  Future<void> _delete(Map<String, dynamic> r) async {
    final ok = await confirmDelete(
      context,
      title: 'Delete this record?',
      message: 'The record will be removed from your activities.',
    );
    if (!ok) return;
    final id = r['id']?.toString();
    if (id == null) return;
    switch (r['kind']) {
      case 'sowing':
        await RecordStore.deleteSowing(id);
        break;
      case 'fertilizer':
        await RecordStore.deleteFertilizer(id);
        break;
      case 'irrigation':
        await RecordStore.deleteIrrigation(id);
        break;
    }
    await _load();
  }

  Future<void> _add(String route) async {
    await context.push(route);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(t.t('activities_hub')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _summaryCard(t),
                _filterRow(t),
                Expanded(
                  child: _filtered.isEmpty
                      ? _empty(t)
                      : ListView.builder(
                          padding: const EdgeInsets.all(AppSpacing.lg),
                          itemCount: _filtered.length,
                          itemBuilder: (_, i) => _row(_filtered[i]),
                        ),
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showAddSheet(t),
        icon: const Icon(Icons.add),
        label: Text(t.t('action_activity')),
      ),
    );
  }

  Widget _summaryCard(AppStrings t) {
    return Container(
      width: double.infinity,
      color: AppTheme.primary,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.t('this_season_spent'),
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
            ),
            const SizedBox(height: 6),
            Text(
              'Rs ${_fmt(_total)}',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppTheme.darkGreen,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${_rows.length} ${t.t('activities').toLowerCase()}',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterRow(AppStrings t) {
    final filters = [
      ['all', t.t('filter_all')],
      ['sowing', t.t('filter_sowing')],
      ['fertilizer', t.t('filter_fertilizer')],
      ['irrigation', t.t('filter_irrigation')],
    ];
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          children: filters.map((f) {
            final selected = f[0] == _filter;
            return Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                label: Text(f[1]),
                selected: selected,
                onSelected: (_) => setState(() => _filter = f[0]),
                selectedColor: AppTheme.primary,
                backgroundColor: Theme.of(context).cardTheme.color,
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
    );
  }

  Widget _empty(AppStrings t) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.assignment_outlined, size: 33, color: AppTheme.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            t.t('no_activities_hub'),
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

  Widget _row(Map<String, dynamic> r) {
    return GestureDetector(
      onLongPress: () => _delete(r),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          border: Border.all(color: AppTheme.cardBorder(context)),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.softAccent(context, AppTheme.lightGreen),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Icon(r['icon'] as IconData,
                  color: AppTheme.primary, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r['title'] as String,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  if ((r['field'] as String).isNotEmpty)
                    Text(
                      r['field'] as String,
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  Text(
                    r['date'] as String,
                    style: TextStyle(
                        fontSize: 11, color: AppTheme.textSecondary(context)),
                  ),
                ],
              ),
            ),
            if ((r['cost'] as double) > 0)
              Text(
                'Rs ${_fmt(r['cost'] as double)}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.red,
                ),
              ),
            IconButton(
              icon: Icon(Icons.delete_outline,
                  size: 18, color: AppTheme.textHint(context)),
              onPressed: () => _delete(r),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddSheet(AppStrings t) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.md),
            Text(
              t.t('choose_activity'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.eco_outlined, size: 18, color: AppTheme.primary),
              title: Text(t.t('action_sowing')),
              onTap: () {
                Navigator.pop(context);
                _add('/records/sowing/add');
              },
            ),
            ListTile(
              leading: const Icon(Icons.spa_outlined, size: 18, color: AppTheme.primary),
              title: Text(t.t('action_fertilizer')),
              onTap: () {
                Navigator.pop(context);
                _add('/records/fertilizer/add');
              },
            ),
            ListTile(
              leading: const Icon(Icons.water_drop_outlined, size: 18, color: AppTheme.blue),
              title: Text(t.t('action_irrigation')),
              onTap: () {
                Navigator.pop(context);
                _add('/records/irrigation/add');
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  String _fmt(num n) {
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
