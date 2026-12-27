import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/sale_store.dart';
import '../../core/utils/units.dart';
import '../../core/utils/confirm.dart';

class HarvestsScreen extends StatefulWidget {
  const HarvestsScreen({super.key});

  @override
  State<HarvestsScreen> createState() => _HarvestsScreenState();
}

class _HarvestsScreenState extends State<HarvestsScreen> {
  List<Map<String, dynamic>> _harvests = [];
  Map<String, double> _fieldAcres = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final harvests = await SaleStore.sortedHarvests();
    final fields = await FieldStore.loadFields();
    final acres = <String, double>{};
    for (final f in fields) {
      acres[(f['id'] ?? '').toString()] = Units.toAcres(
          ((f['area'] ?? 0) as num).toDouble(), (f['unit'] ?? 'Acres').toString());
    }
    if (!mounted) return;
    setState(() {
      _harvests = harvests;
      _fieldAcres = acres;
      _loading = false;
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
        title: Text(t.t('harvests')),
      ),
      body: _harvests.isEmpty
          ? _empty(t)
          : ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.lg),
              itemCount: _harvests.length,
              itemBuilder: (_, i) => _card(t, _harvests[i]),
            ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          await context.push('/harvest/add');
          _load();
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _empty(AppStrings t) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.grass_outlined, size: 33, color: AppTheme.primary),
          const SizedBox(height: AppSpacing.md),
          Text(
            t.t('no_harvests'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.t('no_harvests_hint'),
            style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
          ),
        ],
      ),
    );
  }

  Widget _card(AppStrings t, Map<String, dynamic> h) {
    final fieldName = (h['fieldName'] ?? '').toString();
    final crop = (h['crop'] ?? '').toString();
    final unit = (h['unit'] ?? 'Maund').toString();
    final totalYield = ((h['totalYield'] ?? 0) as num).toDouble();
    final labour = ((h['labourCost'] ?? 0) as num).toDouble();
    final date = (h['date'] ?? '').toString();
    final acres = _fieldAcres[(h['fieldId'] ?? '').toString()] ?? 0;
    final yieldPerAcre =
        acres > 0 ? Units.yieldToMaund(totalYield, unit) / acres : 0.0;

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
                  crop.isEmpty ? fieldName : '$crop · $fieldName',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.more_vert,
                    size: 18, color: AppTheme.textSecondary(context)),
                onSelected: (v) {
                  if (v == 'delete') _delete(t, h);
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(t.t('delete_harvest')),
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
                  '$totalYield $unit · $date',
                  style: TextStyle(
                      fontSize: 12, color: AppTheme.textSecondary(context)),
                ),
              ),
              if (yieldPerAcre > 0)
                Text(
                  '${yieldPerAcre.toStringAsFixed(1)} Maund${t.t('per_acre')}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.primary,
                  ),
                ),
            ],
          ),
          if (labour > 0) ...[
            const SizedBox(height: 4),
            Text(
              '${t.t('harvest_labour')}: ${CurrencyHelper.formatPkr(labour)}',
              style:
                  TextStyle(fontSize: 11, color: AppTheme.textSecondary(context)),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _delete(AppStrings t, Map<String, dynamic> h) async {
    final ok = await confirmDelete(
      context,
      title: t.t('delete_harvest'),
      message: t.t('no_harvests_hint'),
    );
    if (!ok) return;
    final id = h['id'];
    if (id == null) return;
    await SaleStore.deleteHarvest(id.toString());
    _load();
  }
}
