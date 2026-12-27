import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/services/cloud_image_store.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/lease_store.dart';

/// Land-lease / batai agreements with landlords.
///
/// The full rent on every agreement is counted once by
/// `ExpenseStore.totalExpense()` (same idea as credit payables); the screen
/// highlights what is still outstanding and lets the farmer record payments.
class LeaseScreen extends StatefulWidget {
  const LeaseScreen({super.key});

  @override
  State<LeaseScreen> createState() => _LeaseScreenState();
}

class _LeaseScreenState extends State<LeaseScreen> {
  List<LeaseRecord> _records = [];
  double _outstanding = 0;
  double _acres = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final records = await LeaseStore.sorted();
    final outstanding = await LeaseStore.outstanding();
    final acres = await LeaseStore.leasedAcres();
    if (!mounted) return;
    setState(() {
      _records = records;
      _outstanding = outstanding;
      _acres = acres;
      _loading = false;
    });
  }

  String _typeLabel(AppStrings t, String type) {
    switch (type) {
      case 'Cash rent':
        return t.t('lease_type_cash');
      case 'Batai (share)':
        return t.t('lease_type_batai');
      default:
        return t.t('lease_type_lease');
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
        title: Text(t.t('lease_title')),
      ),
      body: Column(
        children: [
          _summary(t),
          Expanded(
            child: _records.isEmpty
                ? _empty(t)
                : ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: _records.length,
                    itemBuilder: (_, i) => _card(t, _records[i]),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await context.push('/lease/add');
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
                    t.t('lease_outstanding'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyHelper.formatPkr(_outstanding),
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
                    t.t('lease_acres'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_num(_acres)} ac',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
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

  Widget _empty(AppStrings t) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.receipt_long_outlined, size: 33, color: AppTheme.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            t.t('no_leases'),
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
              t.t('no_leases_hint'),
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

  Widget _card(AppStrings t, LeaseRecord r) {
    final hasPhoto = r.photoPath.isNotEmpty;
    return GestureDetector(
      onLongPress: () => _confirmDelete(t, r),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
        child: Column(
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: hasPhoto ? () => _viewPhoto(r.photoPath) : null,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppTheme.softAccent(context, AppTheme.lightGreen),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: hasPhoto
                        ? Image(
                            image: CloudImageStore.provider(r.photoPath),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Center(
                              child: Icon(Icons.receipt_long_outlined, size: 18, color: AppTheme.primary),
                            ),
                          )
                        : const Center(
                            child: Icon(Icons.receipt_long_outlined, size: 18, color: AppTheme.primary),
                          ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        r.landlord,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary(context),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_typeLabel(t, r.type)} · '
                        '${_num(r.area)} ${r.areaUnit}'
                        '${r.fieldName.isEmpty ? '' : ' · ${r.fieldName}'}',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary(context),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        r.endDate.isEmpty
                            ? r.startDate
                            : '${r.startDate} → ${r.endDate}',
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
                      CurrencyHelper.formatPkr(r.rent),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: r.settled
                            ? AppTheme.softAccent(context, AppTheme.lightGreen)
                            : AppTheme.amber.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(AppRadius.xl),
                      ),
                      child: Text(
                        r.settled ? t.t('lease_settled') : t.t('lease_due'),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: r.settled
                              ? AppTheme.onSoftAccent(context)
                              : AppTheme.amber,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (!r.settled) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: r.rent <= 0 ? 0 : (r.paid / r.rent).clamp(0, 1),
                        minHeight: 6,
                        backgroundColor: AppTheme.cardBorder(context),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                            AppTheme.primary),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${CurrencyHelper.format(r.paid)} / ${CurrencyHelper.format(r.rent)}',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _payDialog(t, r),
                      child: Text(t.t('lease_pay'), style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        await LeaseStore.markSettled(r.id);
                        _load();
                      },
                      child: Text(t.t('lease_settle'),
                          style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _viewPhoto(String path) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(AppSpacing.md),
        child: InteractiveViewer(
          child: Image(image: CloudImageStore.provider(path)),
        ),
      ),
    );
  }

  Future<void> _payDialog(AppStrings t, LeaseRecord r) async {
    final controller = TextEditingController();
    final amount = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.t('lease_pay')),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: t.t('lease_amount'),
            prefixText: 'Rs ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(t.t('common_cancel')),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.of(ctx).pop(double.tryParse(controller.text.trim())),
            child: Text(t.t('common_save')),
          ),
        ],
      ),
    );
    if (amount == null || amount <= 0) return;
    await LeaseStore.addPayment(r.id, amount);
    _load();
  }

  static String _num(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  Future<void> _confirmDelete(AppStrings t, LeaseRecord r) async {
    final ok = await confirmDelete(
      context,
      title: t.t('delete_lease'),
      message: '${r.landlord} · ${CurrencyHelper.formatPkr(r.rent)}',
    );
    if (!ok) return;
    await LeaseStore.delete(r.id);
    _load();
  }
}
