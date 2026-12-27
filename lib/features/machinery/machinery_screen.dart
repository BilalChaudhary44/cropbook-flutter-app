import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/confirm.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/machinery_store.dart';

/// Machines and their fuel log.
///
/// Purchase cost is shown as an investment figure; the running cost (fuel) is
/// counted once by `ExpenseStore.totalExpense()` so the top card shows the
/// money the season actually spent on diesel.
class MachineryScreen extends StatefulWidget {
  const MachineryScreen({super.key});

  @override
  State<MachineryScreen> createState() => _MachineryScreenState();
}

class _MachineryScreenState extends State<MachineryScreen> {
  List<MachineItem> _machines = [];
  List<FuelRecord> _fuel = [];
  double _fuelTotal = 0;
  double _litres = 0;
  bool _loading = true;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final machines = await MachineryStore.load();
    final fuel = await MachineryStore.sortedFuel();
    final fuelTotal = await MachineryStore.totalFuelCost();
    final litres = await MachineryStore.totalLitres();
    if (!mounted) return;
    setState(() {
      _machines = machines;
      _fuel = fuel;
      _fuelTotal = fuelTotal;
      _litres = litres;
      _loading = false;
    });
  }

  MachineItem? _machineById(String id) {
    for (final m in _machines) {
      if (m.id == id) return m;
    }
    return null;
  }

  String _typeLabel(AppStrings t, String type) {
    switch (type) {
      case 'Tractor':
        return t.t('machinery_tractor');
      case 'Trolley':
        return t.t('machinery_trolley');
      case 'Tube well':
        return t.t('machinery_tube_well');
      case 'Harvester':
        return t.t('machinery_harvester');
      case 'Plough':
        return t.t('machinery_plough');
      case 'Harrow':
        return t.t('machinery_harrow');
      case 'Cultivator':
        return t.t('machinery_cultivator');
      case 'Seeder':
        return t.t('machinery_seeder');
      case 'Rotavator':
        return t.t('machinery_rotavator');
      case 'Sprayer':
        return t.t('machinery_sprayer');
      default:
        return t.t('wt_other');
    }
  }

  String _typeEmoji(String type) {
    switch (type) {
      case 'Tractor':
        return '🚜';
      case 'Trolley':
        return '🛻';
      case 'Tube well':
        return '💧';
      case 'Harvester':
        return '🌾';
      case 'Sprayer':
        return '💨';
      default:
        return '🔧';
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
        title: Text(t.t('machinery_title')),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Row(
            children: [
              _tabButton(t, 0, t.t('machinery_tab_machines')),
              _tabButton(t, 1, t.t('machinery_tab_fuel')),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          _summary(t),
          Expanded(
            child: _tab == 0
                ? (_machines.isEmpty
                    ? _empty(t, '🚜', t.t('no_machinery'),
                        t.t('no_machinery_hint'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        itemCount: _machines.length,
                        itemBuilder: (_, i) => _machineCard(t, _machines[i]),
                      ))
                : (_fuel.isEmpty
                    ? _empty(t, '⛽', t.t('no_fuel'),
                        t.t('no_fuel_hint'))
                    : ListView.builder(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        itemCount: _fuel.length,
                        itemBuilder: (_, i) => _fuelCard(t, _fuel[i]),
                      )),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () async {
          if (_tab == 0) {
            await context.push('/machinery/add');
          } else {
            await context.push('/machinery/fuel/add');
          }
          _load();
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _tabButton(AppStrings t, int index, String label) {
    final selected = _tab == index;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tab = index),
        child: Container(
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: selected ? Colors.white : Colors.transparent,
                width: 3,
              ),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? Colors.white : Colors.white70,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ),
    );
  }

  Widget _summary(AppStrings t) {
    return Container(
      width: double.infinity,
      color: AppTheme.primary,
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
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
                    t.t('machinery_fuel_total'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    CurrencyHelper.formatPkr(_fuelTotal),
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
                    t.t('machinery_litres'),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_num(_litres)} L',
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

  Widget _empty(AppStrings t, String emoji, String title, String hint) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 60)),
          const SizedBox(height: AppSpacing.md),
          Text(
            title,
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
              hint,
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

  Widget _machineCard(AppStrings t, MachineItem m) {
    return GestureDetector(
      onLongPress: () => _confirmDeleteMachine(t, m),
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
                  _typeEmoji(m.type),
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
                    m.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    m.model.isEmpty
                        ? _typeLabel(t, m.type)
                        : '${_typeLabel(t, m.type)} · ${m.model}',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    m.year > 0 ? '${m.year}' : '',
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
                  m.purchaseCost > 0
                      ? CurrencyHelper.formatPkr(m.purchaseCost)
                      : '',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: () async {
                    await context.push('/machinery/edit/${m.id}');
                    _load();
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppTheme.softAccent(context, AppTheme.lightGreen),
                      borderRadius: BorderRadius.circular(AppRadius.xl),
                    ),
                    child: Text(
                      t.t('common_edit'),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.onSoftAccent(context),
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

  Widget _fuelCard(AppStrings t, FuelRecord f) {
    final machine = _machineById(f.machineId);
    return GestureDetector(
      onLongPress: () => _confirmDeleteFuel(t, f),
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
                color: AppTheme.softAccent(context, AppTheme.amber)
                    .withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: const Center(
                child: Icon(Icons.local_gas_station_outlined, size: 18, color: AppTheme.primary),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    machine?.name ?? t.t('no_machinery'),
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_num(f.litres)} L × ${CurrencyHelper.format(f.ratePerLitre)}'
                    '${f.hours > 0 ? ' · ${_num(f.hours)} ${t.t('machinery_hours')}' : ''}'
                    '${f.fieldName.isEmpty ? '' : ' · ${f.fieldName}'}',
                    style: TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary(context),
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    f.date,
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
              CurrencyHelper.formatPkr(f.cost),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _num(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toString();

  Future<void> _confirmDeleteMachine(AppStrings t, MachineItem m) async {
    final ok = await confirmDelete(
      context,
      title: t.t('delete_machinery'),
      message: m.name,
    );
    if (!ok) return;
    await MachineryStore.delete(m.id);
    _load();
  }

  Future<void> _confirmDeleteFuel(AppStrings t, FuelRecord f) async {
    final ok = await confirmDelete(
      context,
      title: t.t('delete_fuel'),
      message: CurrencyHelper.formatPkr(f.cost),
    );
    if (!ok) return;
    await MachineryStore.deleteFuel(f.id);
    _load();
  }
}
