import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/credit_store.dart';
import '../../core/utils/currency_helper.dart';

/// The udhaar (credit) ledger: money the farmer owes, and money owed to him.
///
/// Payables count as expenses; receivables become income only as they are
/// actually received. This screen is the single place to record both.
class CreditScreen extends StatefulWidget {
  const CreditScreen({super.key});

  @override
  State<CreditScreen> createState() => _CreditScreenState();
}

class _CreditScreenState extends State<CreditScreen> {
  List<CreditEntry> _all = [];
  double _toPay = 0;
  double _toReceive = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final all = await CreditStore.sorted();
    final toPay = await CreditStore.payableOutstanding();
    final toReceive = await CreditStore.receivableOutstanding();
    if (!mounted) return;
    setState(() {
      _all = all;
      _toPay = toPay;
      _toReceive = toReceive;
      _loading = false;
    });
  }

  List<CreditEntry> _of(bool payable) =>
      _all.where((e) => e.isPayable == payable).toList();

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
          ),
          title: Text(t.t('credit_title')),
        ),
        body: Column(
          children: [
            _summary(t),
            TabBar(
              labelColor: AppTheme.primary,
              unselectedLabelColor: AppTheme.textSecondary(context),
              indicatorColor: AppTheme.primary,
              tabs: [
                Tab(text: t.t('credit_i_owe')),
                Tab(text: t.t('credit_owed_to_me')),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _list(t, _of(true), true),
                  _list(t, _of(false), false),
                ],
              ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: AppTheme.primary,
          foregroundColor: Colors.white,
          onPressed: () async {
            await context.push('/credit/add');
            _load();
          },
          child: const Icon(Icons.add),
        ),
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
            child: _summaryCard(
              t.t('to_pay'),
              CurrencyHelper.formatPkr(_toPay),
              AppTheme.red,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: _summaryCard(
              t.t('to_receive'),
              CurrencyHelper.formatPkr(_toReceive),
              AppTheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _list(AppStrings t, List<CreditEntry> entries, bool payable) {
    if (entries.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(payable ? '📤' : '📥', style: const TextStyle(fontSize: 54)),
            const SizedBox(height: AppSpacing.md),
            Text(
              t.t('no_credit'),
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Text(
                t.t('no_credit_hint'),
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
    return ListView.builder(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: entries.length,
      itemBuilder: (_, i) => _card(t, entries[i]),
    );
  }

  Widget _card(AppStrings t, CreditEntry e) {
    final progress = e.amount <= 0 ? 0.0 : (e.paid / e.amount).clamp(0.0, 1.0);
    final accent = e.isPayable ? AppTheme.red : AppTheme.primary;

    return GestureDetector(
      onLongPress: () => _confirmDelete(t, e),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(
                    e.isPayable ? Icons.call_made : Icons.call_received,
                    size: 20,
                    color: accent,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.person,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary(context),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _meta(t, e),
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary(context),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      CurrencyHelper.formatPkr(e.outstanding),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: e.settled
                            ? AppTheme.textSecondary(context)
                            : AppTheme.textPrimary(context),
                      ),
                    ),
                    Text(
                      t.t('credit_outstanding'),
                      style: TextStyle(
                        fontSize: 10,
                        color: AppTheme.textHint(context),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: AppTheme.cardBorder(context),
                valueColor: AlwaysStoppedAnimation(accent),
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${t.t('credit_paid')}: '
                  '${CurrencyHelper.formatPkr(e.paid)} / '
                  '${CurrencyHelper.formatPkr(e.amount)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                if (e.settled)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.softAccent(context, AppTheme.lightGreen),
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                    ),
                    child: Text(
                      t.t('settled'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onSoftAccent(context),
                      ),
                    ),
                  )
                else ...[
                  _action(
                    t.t('add_payment'),
                    Icons.payments_outlined,
                    () => _addPayment(t, e),
                  ),
                  const SizedBox(width: 8),
                  _action(
                    t.t('settle'),
                    Icons.check_circle_outline,
                    () async {
                      await CreditStore.settle(e.id);
                      _load();
                    },
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _meta(AppStrings t, CreditEntry e) {
    final parts = <String>[];
    if (e.fieldName.isNotEmpty) parts.add(e.fieldName);
    parts.add(e.dueDate.isEmpty
        ? '${t.t('due_on')}: ${t.t('no_due_date')}'
        : '${t.t('due_on')}: ${e.dueDate}');
    return parts.join(' · ');
  }

  Widget _action(String label, IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppTheme.softAccent(context, AppTheme.lightGreen),
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: AppTheme.onSoftAccent(context)),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: AppTheme.onSoftAccent(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _addPayment(AppStrings t, CreditEntry e) async {
    final controller = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.t('add_payment')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${e.person} · ${t.t('credit_outstanding')}: '
              '${CurrencyHelper.formatPkr(e.outstanding)}',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: controller,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: t.t('payment_amount'),
                prefixText: 'Rs ',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(t.t('common_cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(t.t('common_save')),
          ),
        ],
      ),
    );

    if (result != true || !mounted) {
      controller.dispose();
      return;
    }
    final amount = double.tryParse(controller.text.trim()) ?? 0;
    controller.dispose();
    if (amount <= 0) return;

    await CreditStore.addPayment(e.id, amount);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(t.t('credit_saved'))),
    );
    _load();
  }

  Future<void> _confirmDelete(AppStrings t, CreditEntry e) async {
    final ok = await confirmDelete(
      context,
      title: t.t('delete_credit'),
      message: '${e.person} · ${CurrencyHelper.formatPkr(e.amount)}',
    );
    if (!ok) return;
    await CreditStore.delete(e.id);
    _load();
  }
}

