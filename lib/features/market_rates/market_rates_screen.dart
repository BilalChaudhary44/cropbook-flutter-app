import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/market_rates_service.dart';
import '../../core/utils/market_rates_store.dart';
import '../../core/utils/weather_store.dart';

/// Daily mandi (wholesale) prices.
///
/// The board comes from AMIS Punjab (`amis.pk`, free government data, no API
/// key). It is cached on the phone so the last prices still show offline, and
/// the farmer can also type in their own price for any crop the board misses.
class MarketRatesScreen extends StatefulWidget {
  const MarketRatesScreen({super.key});

  @override
  State<MarketRatesScreen> createState() => _MarketRatesScreenState();
}

class _MarketRatesScreenState extends State<MarketRatesScreen> {
  MarketBoard? _board;
  List<MarketRate> _manual = [];
  List<MarketRate> _filtered = [];
  final _searchController = TextEditingController();

  late AmisCity _city;
  bool _loading = true;
  bool _refreshing = false;
  bool _offline = false;

  @override
  void initState() {
    super.initState();
    _city = MarketRateService.cities.first;
    _searchController.addListener(_applyFilter);
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final board = await MarketRateStore.loadBoard();
    final manual = await MarketRateStore.loadManual();

    var city = MarketRateService.cities.first;
    if (board?.cityId != null) {
      city = MarketRateService.cities.firstWhere(
        (c) => c.id == board!.cityId,
        orElse: () => city,
      );
    } else {
      final loc = await WeatherStore.loadLocation();
      final match =
          loc == null ? null : MarketRateService.cityByName(loc['city'] ?? '');
      city = match ?? city;
    }

    if (!mounted) return;
    setState(() {
      _board = board;
      _manual = manual;
      _city = city;
      _loading = false;
    });
    _applyFilter();

    if (board == null ||
        board.rates.isEmpty ||
        !MarketRateStore.isFresh(board.syncedAt)) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() {
      _refreshing = true;
      _offline = false;
    });
    try {
      final rates = await MarketRateService.fetchCity(_city);
      await MarketRateStore.saveBoard(
        city: _city.name,
        cityId: _city.id,
        rates: rates,
      );
      final board = await MarketRateStore.loadBoard();
      if (!mounted) return;
      setState(() {
        _board = board;
        _refreshing = false;
      });
      _applyFilter();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _refreshing = false;
        _offline = true;
      });
    }
  }

  void _applyFilter() {
    final board = _board;
    if (board == null) {
      _filtered = [];
      return;
    }
    final q = _searchController.text.trim().toLowerCase();
    setState(() {
      _filtered = q.isEmpty
          ? board.rates
          : board.rates
              .where((r) => r.commodity.toLowerCase().contains(q))
              .toList();
    });
  }

  Future<void> _pickCity() async {
    final picked = await showModalBottomSheet<AmisCity>(
      context: context,
      showDragHandle: true,
      builder: (_) => _CityPicker(selected: _city),
    );
    if (picked == null || picked.id == _city.id) return;
    setState(() => _city = picked);
    await _refresh();
  }

  Future<void> _addManual({MarketRate? existing}) async {
    final t = AppStrings.of(context);
    final result = await showDialog<_ManualRateResult>(
      context: context,
      builder: (_) => _ManualRateDialog(t: t, existing: existing),
    );
    if (result == null) return;

    await MarketRateStore.addManual(
      commodity: result.commodity,
      fqpQ: MarketRateStore.fromMaund(result.maundPrice),
      date: result.date,
    );
    await _reloadManual();
    if (mounted) _snack(t.t('market_saved'));
  }

  Future<void> _reloadManual() async {
    final manual = await MarketRateStore.loadManual();
    if (!mounted) return;
    setState(() => _manual = manual);
  }

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(t.t('market_title')),
        actions: [
          IconButton(
            tooltip: t.t('market_refresh'),
            icon: _refreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                            ),
                  )
                : const Icon(Icons.refresh),
            onPressed: _refreshing ? null : _refresh,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _cityCard(t),
                if (_offline) ...[
                  const SizedBox(height: AppSpacing.md),
                  _offlineBanner(t),
                ],
                const SizedBox(height: AppSpacing.lg),
                _manualSection(t),
                const SizedBox(height: AppSpacing.xl),
                _boardSection(t),
                const SizedBox(height: 40),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        foregroundColor: Colors.white,
        onPressed: () => _addManual(),
        icon: const Icon(Icons.add),
        label: Text(t.t('market_add')),
      ),
    );
  }

  Widget _cityCard(AppStrings t) {
    final synced = _board?.syncedAt;
    final fresh = MarketRateStore.isFresh(synced);
    final city = _board?.city ?? _city.name;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.storefront_outlined, color: AppTheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  city,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ),
              TextButton(
                onPressed: _pickCity,
                child: Text(t.t('market_change_city')),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.calendar_today_outlined,
                  size: 13, color: AppTheme.textSecondary(context)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  synced == null
                      ? t.t('market_never')
                      : '${t.t('market_updated')}: '
                          '${_dateLabel(synced, t)}'
                          '${fresh ? '' : ' (${t.t('market_stale')})'}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            '${t.t('market_source')}: ${MarketRateService.sourceName} · '
            '${t.t('market_maund_note')}',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _offlineBanner(AppStrings t) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppTheme.softAccent(context, AppTheme.amber),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: AppTheme.amber, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              t.t('market_offline'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.amber,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _manualSection(AppStrings t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.edit_outlined, size: 18, color: AppTheme.primary),
            const SizedBox(width: 8),
            Text(
              t.t('market_my_prices'),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (_manual.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
            child: Text(
              t.t('market_no_manual'),
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary(context),
              ),
            ),
          )
        else
          ..._manual.map((r) => _manualTile(t, r)),
      ],
    );
  }

  Widget _manualTile(AppStrings t, MarketRate r) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: ListTile(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.lg)),
        leading: const Icon(Icons.edit_note, color: AppTheme.primary),
        title: Text(
          r.commodity,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary(context),
          ),
        ),
        subtitle: Text(
          r.updatedAt == null
              ? t.t('market_my_price')
              : '${t.t('market_my_price')} · ${DateHelpers.format(r.updatedAt!)}',
          style: TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary(context),
          ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Rs ${_money(r.fqpMaund)}\n${t.t('market_per_maund')}',
              textAlign: TextAlign.start,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.bold,
                color: AppTheme.primary,
              ),
            ),
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert,
                  color: AppTheme.textSecondary(context)),
              onSelected: (value) {
                if (value == 'edit') _addManual(existing: r);
                if (value == 'delete') _confirmDelete(t, r);
              },
              itemBuilder: (_) => [
                PopupMenuItem(value: 'edit', child: Text(t.t('market_edit'))),
                PopupMenuItem(
                  value: 'delete',
                  child: Text(
                    t.t('market_delete'),
                    style: const TextStyle(color: AppTheme.red),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(AppStrings t, MarketRate r) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(t.t('market_delete_title')),
        content: Text(t.t('market_delete_message')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t.t('common_cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              t.t('market_delete'),
              style: const TextStyle(color: AppTheme.red),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await MarketRateStore.deleteManual(r.id);
    await _reloadManual();
    if (mounted) _snack(t.t('market_deleted'));
  }

  Widget _boardSection(AppStrings t) {
    final board = _board;
    if (board == null || board.rates.isEmpty) {
      return _empty(t);
    }

    final grouped = <String, List<MarketRate>>{};
    for (final r in _filtered) {
      final key = r.category.isEmpty ? t.t('market_other') : r.category;
      grouped.putIfAbsent(key, () => []).add(r);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: t.t('market_search'),
            prefixIcon: const Icon(Icons.search),
            isDense: true,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
          ),
        ),
        const SizedBox(height: 14),
        if (_filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 30),
            child: Center(
              child: Text(
                t.t('market_no_match'),
                style: TextStyle(color: AppTheme.textSecondary(context)),
              ),
            ),
          )
        else
          ...grouped.entries.expand((entry) => [
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 6),
                  child: Text(
                    entry.key,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ),
                ...entry.value.map((r) => _boardTile(r)),
              ]),
      ],
    );
  }

  Widget _boardTile(MarketRate r) {
    final range = (r.minMaund != null && r.maxMaund != null)
        ? 'Rs ${_money(r.minMaund!)} – ${_money(r.maxMaund!)} / 100 kg'
        : 'Rs ${_money(r.fqpQ)} / 100 kg';
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  r.commodity,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  range,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Rs ${_money(r.fqpMaund)}',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primary,
                ),
              ),
              Text(
                'per maund',
                style: TextStyle(
                  fontSize: 10,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _empty(AppStrings t) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 16),
      child: Column(
        children: [
          const Icon(Icons.local_offer_outlined, size: 31, color: AppTheme.primary),
          const SizedBox(height: 14),
          Text(
            t.t('market_none'),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            t.t('market_none_hint'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary(context),
            ),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: _refreshing ? null : _refresh,
            icon: const Icon(Icons.refresh),
            label: Text(t.t('market_refresh')),
          ),
        ],
      ),
    );
  }

  String _dateLabel(DateTime date, AppStrings t) {
    final today = DateTime.now();
    if (date.year == today.year &&
        date.month == today.month &&
        date.day == today.day) {
      return t.t('market_today');
    }
    return DateHelpers.format(date);
  }

  String _money(double value) {
    final rounded = value.roundToDouble();
    return rounded.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (m) => ',',
        );
  }
}

/// Bottom sheet that lists the AMIS mandis.
class _CityPicker extends StatefulWidget {
  const _CityPicker({required this.selected});

  final AmisCity selected;

  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final matches = MarketRateService.cities
        .where((c) => c.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    return SizedBox(
      height: 520,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search mandi',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: matches.length,
              itemBuilder: (_, i) {
                final c = matches[i];
                return ListTile(
                  title: Text(c.name),
                  trailing: c.id == widget.selected.id
                      ? const Icon(Icons.check, color: AppTheme.primary)
                      : null,
                  onTap: () => Navigator.pop(context, c),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Values returned by the manual-price dialog.
class _ManualRateResult {
  final String commodity;
  final double maundPrice;
  final DateTime? date;

  const _ManualRateResult({
    required this.commodity,
    required this.maundPrice,
    this.date,
  });
}

class _ManualRateDialog extends StatefulWidget {
  const _ManualRateDialog({required this.t, this.existing});

  final AppStrings t;
  final MarketRate? existing;

  @override
  State<_ManualRateDialog> createState() => _ManualRateDialogState();
}

class _ManualRateDialogState extends State<_ManualRateDialog> {
  final _formKey = GlobalKey<FormState>();
  final _commodityController = TextEditingController();
  final _priceController = TextEditingController();
  DateTime? _date;

  static const List<String> _suggestions = [
    'Wheat',
    'Rice',
    'Maize',
    'Cotton',
    'Sugarcane',
    'Potato',
    'Onion',
  ];

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _commodityController.text = existing.commodity;
      _priceController.text =
          existing.fqpMaund.roundToDouble().toStringAsFixed(0);
      _date = existing.updatedAt;
    } else {
      _date = DateTime.now();
    }
  }

  @override
  void dispose() {
    _commodityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.pop(
      context,
      _ManualRateResult(
        commodity: _commodityController.text.trim(),
        maundPrice: double.tryParse(_priceController.text.trim()) ?? 0,
        date: _date,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.t;
    return AlertDialog(
      title: Text(
        widget.existing == null ? t.t('market_add') : t.t('market_edit'),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _commodityController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: t.t('market_commodity'),
                prefixIcon: const Icon(Icons.grass_outlined),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? t.t('market_commodity_required')
                  : null,
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: _suggestions
                  .map((s) => ActionChip(
                        label: Text(s, style: const TextStyle(fontSize: 12)),
                        onPressed: () =>
                            _commodityController.text = s,
                      ))
                  .toList(),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _priceController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: t.t('market_price'),
                prefixIcon: const Icon(Icons.attach_money_outlined),
                helperText: t.t('market_maund_note'),
              ),
              validator: (v) {
                final n = double.tryParse(v?.trim() ?? '');
                if (n == null || n <= 0) return t.t('market_price_required');
                return null;
              },
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.calendar_today_outlined, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _date == null
                        ? t.t('market_date')
                        : DateHelpers.format(_date!),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                TextButton(
                  onPressed: _pickDate,
                  child: Text(t.t('market_pick_date')),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t.t('common_cancel')),
        ),
        TextButton(
          onPressed: _save,
          child: Text(t.t('common_save')),
        ),
      ],
    );
  }
}
