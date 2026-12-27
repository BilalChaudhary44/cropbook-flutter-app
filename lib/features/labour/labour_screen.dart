import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/labour_store.dart';

/// Every piece of hired farm work, with the cost it added to the season.
///
/// Labour cost is a real expense and is counted once by
/// `ExpenseStore.totalExpense()`, so the top card also shows how much is still
/// owed to workers.
class LabourScreen extends StatefulWidget {
  const LabourScreen({super.key});

  @override
  State<LabourScreen> createState() => _LabourScreenState();
}

class _LabourScreenState extends State<LabourScreen> {
  List<LabourRecord> _records = [];
  double _total = 0;
  double _unpaid = 0;
  bool _loading = true;
  String _filter = 'All';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final records = await LabourStore.sorted();
    final total = await LabourStore.totalCost();
    final unpaid = await LabourStore.unpaidTotal();
    if (!mounted) return;
    setState(() {
      _records = records;
      _total = total;
      _unpaid = unpaid;
      _loading = false;
    });
  }

  List<LabourRecord> get _filtered => _filter == 'All'
      ? _records
      : _records.where((r) => r.workType == _filter).toList();

  String _workLabel(AppStrings t, String type) {
    switch (type) {
      case 'Sowing':
        return t.t('wt_sowing');
      case 'Weeding':
        return t.t('wt_weeding');
      case 'Spraying':
        return t.t('wt_spraying');
      case 'Fertilizer':
        return t.t('wt_fertilizer');
      case 'Harvest':
        return t.t('wt_harvest');
      case 'Irrigation':
        return t.t('wt_irrigation');
      default:
        return t.t('wt_other');
    }
  }

  String _workEmoji(String type) {
    switch (type) {
      case 'Sowing':
        return '🌱';
      case 'Weeding':
        return '🌿';
      case 'Spraying':
        return '💨';
      case 'Fertilizer':
        return '🧪';
      case 'Harvest':
        return '🌾';
      case 'Irrigation':
        return '💧';
      default:
        return '👨‍🌾';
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
        title: Text(t.t('labour_title')),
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
          await context.push('/labour/add');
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
                    t.t('labour_total_cost'),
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
                    t.t('labour_unpaid_total'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyHelper.formatPkr(_unpaid),
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.amber,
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
    final types = <String>['All', ...LabourStore.workTypes];
    return Container(
      color: Theme.of(context).cardColor,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        child: Row(
          children: types.map((f) {
            final selected = f == _filter;
            final label = f == 'All' ? t.t('filter_all') : _workLabel(t, f);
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
                  color:
                      selected ? Colors.white : AppTheme.textPrimary(context),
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
          t.t('no_labour'),
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary(context)),
        ),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.person_outline, size: 33, color: AppTheme.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            t.t('no_labour'),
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
              t.t('no_labour_hint'),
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

  Widget _card(AppStrings t, LabourRecord r) {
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
                color: AppTheme.softAccent(context, AppTheme.lightGreen),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Center(
                child: Text(
                  _workEmoji(r.workType),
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
                    r.worker.isEmpty ? _workLabel(t, r.workType) : r.worker,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_workLabel(t, r.workType)} · '
                    '${_num(r.days)} × ${CurrencyHelper.format(r.rate)}'
                    '${r.fieldName.isEmpty ? '' : ' · ${r.fieldName}'}',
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  CurrencyHelper.formatPkr(r.amount),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () async {
                    await LabourStore.togglePaid(r.id);
                    _load();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: r.paid
                          ? AppTheme.softAccent(context, AppTheme.lightGreen)
                          : AppTheme.amber.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                    ),
                    child: Text(
                      r.paid ? t.t('labour_paid') : t.t('labour_unpaid'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: r.paid
                            ? AppTheme.onSoftAccent(context)
                            : AppTheme.amber,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  static String _num(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  Future<void> _confirmDelete(AppStrings t, LabourRecord r) async {
    final ok = await confirmDelete(
      context,
      title: t.t('delete_labour'),
      message: '${r.worker.isEmpty ? _workLabel(t, r.workType) : r.worker} · '
          '${CurrencyHelper.formatPkr(r.amount)}',
    );
    if (!ok) return;
    await LabourStore.delete(r.id);
    _load();
  }
}
