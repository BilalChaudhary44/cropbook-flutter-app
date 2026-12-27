import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/pest_store.dart';

/// The farmer's pest diary: every sighting with severity, action taken and
/// the cost of the treatment.
///
/// Spray cost entered here is counted once by `ExpenseStore.totalExpense()`,
/// same as every other module cost.
class PestScreen extends StatefulWidget {
  const PestScreen({super.key});

  @override
  State<PestScreen> createState() => _PestScreenState();
}

class _PestScreenState extends State<PestScreen> {
  List<PestRecord> _records = [];
  double _total = 0;
  int _high = 0;
  bool _loading = true;
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final records = await PestStore.sorted();
    final total = await PestStore.totalCost();
    final high = await PestStore.highCount();
    if (!mounted) return;
    setState(() {
      _records = records;
      _total = total;
      _high = high;
      _loading = false;
    });
  }

  List<PestRecord> get _filtered => _filter == 'All'
      ? _records
      : _records.where((r) => r.severity == _filter).toList();

  String _severityLabel(AppStrings t, String severity) {
    switch (severity) {
      case 'Low':
        return t.t('pest_low');
      case 'Medium':
        return t.t('pest_medium');
      case 'High':
        return t.t('pest_high');
      default:
        return severity;
    }
  }

  String _actionLabel(AppStrings t, String action) {
    switch (action) {
      case 'Spray':
        return t.t('pest_action_spray');
      case 'Cultural':
        return t.t('pest_action_cultural');
      case 'Biological':
        return t.t('pest_action_biological');
      case 'Monitoring':
        return t.t('pest_action_monitoring');
      default:
        return t.t('wt_other');
    }
  }

  Color _severityColor(String severity) {
    switch (severity) {
      case 'High':
        return AppTheme.red;
      case 'Medium':
        return AppTheme.amber;
      default:
        return AppTheme.primary;
    }
  }

  String _severityEmoji(String severity) {
    switch (severity) {
      case 'High':
        return '🐛';
      case 'Medium':
        return '🐜';
      default:
        return '🪲';
    }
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(t.t('pest_title')),
      ),
      body: Column(
        children: [
          _summary(t),
          _filters(t),
          Expanded(
            child: _filtered.isEmpty
                ? _empty(t)
                : ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) => _card(t, _filtered[i]),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await context.push('/pests/add');
          _load();
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _summary(AppStrings t) {
    return Container(
      width: double.infinity,
      color: AppTheme.primary,
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('pest_total_cost'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyHelper.formatPkr(_total),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.red,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.t('pest_high_severity'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$_high',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: _high > 0 ? AppTheme.red : AppTheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters(AppStrings t) {
    final types = <String>['All', ...PestStore.severities];
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          children: types.map((f) {
            final selected = f == _filter;
            final label =
                f == 'All' ? t.t('filter_all') : _severityLabel(t, f);
            return Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: selected,
                onSelected: (_) => setState(() => _filter = f),
                selectedColor: AppTheme.primary,
                backgroundColor: Theme.of(context).cardColor,
                side: BorderSide(
                  color:
                      selected ? AppTheme.primary : AppTheme.cardBorder(context),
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
    if (_records.isNotEmpty) {
      return Center(
        child: Text(
          t.t('no_pests'),
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary(context)),
        ),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.bug_report_outlined, size: 33, color: AppTheme.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            t.t('no_pests'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              t.t('no_pests_hint'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(AppStrings t, PestRecord r) {
    return GestureDetector(
      onLongPress: () => _confirmDelete(t, r),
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
                color: _severityColor(r.severity).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Center(
                child: Text(
                  _severityEmoji(r.severity),
                  style: const TextStyle(fontSize: 22),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.pestName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_severityLabel(t, r.severity)} · ${_actionLabel(t, r.action)}'
                    '${r.fieldName.isEmpty ? '' : ' · ${r.fieldName}'}'
                    '${r.product.isEmpty ? '' : ' · ${r.product}'}',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    r.date,
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textHint(context),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              r.cost > 0 ? CurrencyHelper.formatPkr(r.cost) : '',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(AppStrings t, PestRecord r) async {
    final ok = await confirmDelete(
      context,
      title: t.t('delete_pest'),
      message: r.pestName,
    );
    if (!ok) return;
    await PestStore.delete(r.id);
    _load();
  }
}
