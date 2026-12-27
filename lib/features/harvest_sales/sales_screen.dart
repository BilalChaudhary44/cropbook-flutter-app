import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/sale_store.dart';
import '../../core/utils/confirm.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key});

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  List<Map<String, dynamic>> _sales = [];
  bool _loading = true;
  bool _searching = false;
  String _query = '';
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final sales = await SaleStore.sortedSales();
    if (!mounted) return;
    setState(() {
      _sales = sales;
      _loading = false;
    });
  }

  double get _total =>
      _sales.fold(0.0, (s, e) => s + ((e['netAmount'] ?? 0) as num).toDouble());

  double get _pendingAmount {
    return _sales.fold(
        0.0, (s, e) => s + SaleStore.outstandingOf(e));
  }

  int get _pending {
    return _sales.where((s) => (s['status'] ?? '') != 'Paid').length;
  }

  List<Map<String, dynamic>> get _filtered {
    if (_query.trim().isEmpty) return _sales;
    final q = _query.toLowerCase();
    return _sales.where((s) {
      final field = (s['fieldName'] ?? '').toString().toLowerCase();
      final buyer = (s['buyer'] ?? '').toString().toLowerCase();
      return field.contains(q) || buyer.contains(q);
    }).toList();
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) {
        _query = '';
        _searchController.clear();
      }
    });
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
        title: _searching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: TextStyle(color: AppTheme.textPrimary(context)),
                cursorColor: AppTheme.primary,
                decoration: InputDecoration(
                  hintText: t.t('search_sales_hint'),
                  hintStyle: TextStyle(color: AppTheme.textHint(context)),
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _query = v),
              )
            : Text(t.t('harvest_sales')),
        actions: [
          IconButton(
            tooltip: t.t('harvests'),
            onPressed: () async {
              await context.push('/harvests');
              _load();
            },
            icon: const Icon(Icons.inventory_2_outlined),
          ),
          IconButton(
            onPressed: _toggleSearch,
            icon: Icon(_searching ? Icons.close : Icons.search),
          ),
        ],
      ),
      body: Column(
        children: [
          // Top summary card
          Container(
            width: double.infinity,
            color: AppTheme.primary,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppTheme.darkGreen,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          t.t('total_sales_season'),
                          style: const TextStyle(
                              fontSize: 12, color: Colors.white70),
                        ),
                      ),
                      Text(
                        '${_sales.length} ${t.t('sale')}',
                        style: const TextStyle(fontSize: 12, color: Colors.white70),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    CurrencyHelper.formatPkr(_total),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  if (_pendingAmount > 0) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.schedule,
                            size: 14, color: Colors.white70),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${t.t('still_to_receive')}: '
                            '${CurrencyHelper.formatPkr(_pendingAmount)}',
                            style: const TextStyle(
                                fontSize: 12, color: Colors.white70),
                          ),
                        ),
                        Text(
                          '$_pending ${t.t('payments_pending')}',
                          style: const TextStyle(
                              fontSize: 11, color: Colors.white70),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Recent header
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    t.t('recent_sales'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    await context.push('/harvest/add');
                    _load();
                  },
                  icon: const Icon(Icons.add, size: 16),
                  label: Text(t.t('add_harvest_short'),
                      style: const TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(foregroundColor: AppTheme.primary),
                ),
              ],
            ),
          ),

          // List
          Expanded(
            child: _filtered.isEmpty
                ? _empty(t)
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: _filtered.length,
                    itemBuilder: (_, i) => _saleCard(t, _filtered[i]),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await context.push('/sales/add');
          _load();
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _empty(AppStrings t) {
    if (_sales.isNotEmpty) {
      return Center(
        child: Text(
          t.t('no_sales_search'),
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary(context)),
        ),
      );
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.agriculture_outlined, size: 33, color: AppTheme.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            t.t('no_sales'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.t('no_sales_hint'),
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
          ),
        ],
      ),
    );
  }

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

  Color _statusColor(String status) {
    switch (status) {
      case 'Paid':
        return AppTheme.primary;
      case 'Partial':
        return AppTheme.blue;
      default:
        return AppTheme.amber;
    }
  }

  Widget _saleCard(AppStrings t, Map<String, dynamic> s) {
    final fieldName = s['fieldName'] ?? '';
    final buyer = s['buyer'] ?? '';
    final qty = s['quantity'] ?? 0;
    final net = (s['netAmount'] ?? 0) as num;
    final status = (s['status'] ?? 'Pending').toString();
    final date = s['date'] ?? '';
    final outstanding = SaleStore.outstandingOf(s);

    final statusColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '$fieldName – $qty Maund',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ),
              Text(
                CurrencyHelper.formatPkr(net),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.darkGreen,
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.more_vert,
                    size: 18, color: AppTheme.textSecondary(context)),
                onSelected: (v) {
                  if (v == 'paid') _markPaid(s);
                  if (v == 'pay') _addPayment(t, s);
                  if (v == 'delete') _delete(t, s);
                },
                itemBuilder: (_) => [
                  if (status != 'Paid')
                    PopupMenuItem(
                      value: 'pay',
                      child: Text(t.t('add_payment')),
                    ),
                  if (status != 'Paid')
                    PopupMenuItem(
                      value: 'paid',
                      child: Text(t.t('mark_paid')),
                    ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(t.t('delete_sale')),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${t.t('buyer')}: $buyer',
                  style: TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary(context)),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                ),
                child: Text(
                  _statusLabel(t, status),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Expanded(
                child: Text(
                  date,
                  style: TextStyle(
                      fontSize: 11, color: AppTheme.textSecondary(context)),
                ),
              ),
              if (outstanding > 0)
                Text(
                  '${t.t('remaining')}: ${CurrencyHelper.formatPkr(outstanding)}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.amber,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _addPayment(AppStrings t, Map<String, dynamic> s) async {
    final controller = TextEditingController();
    final outstanding = SaleStore.outstandingOf(s);

    final amount = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.t('add_payment')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${t.t('remaining')}: ${CurrencyHelper.formatPkr(outstanding)}',
              style: TextStyle(
                  fontSize: 12, color: AppTheme.textSecondary(ctx)),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              autofocus: true,
              decoration: InputDecoration(labelText: t.t('payment_amount')),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t.t('common_cancel')),
          ),
          ElevatedButton(
            onPressed: () {
              final v = double.tryParse(controller.text.trim()) ?? 0;
              Navigator.pop(ctx, v);
            },
            child: Text(t.t('common_save')),
          ),
        ],
      ),
    );

    if (amount == null || amount <= 0) return;
    await SaleStore.addPayment(s['id'].toString(), amount);
    _load();
  }

  Future<void> _markPaid(Map<String, dynamic> s) async {
    await SaleStore.markPaid(s['id'].toString());
    _load();
  }

  Future<void> _delete(AppStrings t, Map<String, dynamic> s) async {
    final ok = await confirmDelete(
      context,
      title: t.t('delete_sale'),
      message: t.t('delete_sale_msg'),
    );
    if (!ok) return;
    final id = s['id'];
    if (id == null) return;
    await SaleStore.deleteSale(id.toString());
    _load();
  }
}
