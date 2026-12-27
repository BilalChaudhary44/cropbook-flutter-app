import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/services/cloud_image_store.dart';
import '../../core/utils/budget_store.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/expense_store.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/labour_store.dart';
import '../../core/utils/record_store.dart';
import '../../core/utils/sale_store.dart';
import '../../core/utils/units.dart';
import '../../core/utils/user_store.dart';
import '../../core/widgets/location_map.dart';

class FieldDetailsScreen extends StatefulWidget {
  final String fieldId;

  const FieldDetailsScreen({super.key, required this.fieldId});

  @override
  State<FieldDetailsScreen> createState() => _FieldDetailsScreenState();
}

class _FieldDetailsScreenState extends State<FieldDetailsScreen> {
  static const _bg = Color(0xFFF5F7F2);
  static const _forest = Color(0xFF173F35);
  static const _primary = Color(0xFF286B50);
  static const _fresh = Color(0xFF76A878);
  static const _gold = Color(0xFFD5A447);
  static const _card = Colors.white;
  static const _text = Color(0xFF1D2924);
  static const _muted = Color(0xFF78847D);
  static const _border = Color(0xFFE3EAE1);
  Map<String, dynamic>? _field;
  List<Map<String, dynamic>> _sowing = [];
  List<Map<String, dynamic>> _fertilizer = [];
  List<Map<String, dynamic>> _irrigation = [];
  List<Map<String, dynamic>> _harvests = [];
  List<Map<String, dynamic>> _manualExpenses = [];
  double _spentSoFar = 0;
  double _budget = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  double _sumList(List<Map<String, dynamic>> records, String key) {
    double total = 0;
    for (final r in records) {
      total += ((r[key] ?? 0) as num).toDouble();
    }
    return total;
  }

  Future<void> _load() async {
    final fields = await FieldStore.loadFields();
    final field = fields.firstWhere(
      (f) => f['id'] == widget.fieldId,
      orElse: () => <String, dynamic>{},
    );

    if (field.isEmpty) {
      if (!mounted) return;
      setState(() {
        _field = null;
        _loading = false;
      });
      return;
    }

    final fieldName = (field['name'] ?? '').toString();
    final fieldArea = ((field['area'] ?? 0) as num).toDouble();

    final sowing = (await RecordStore.loadSowing())
        .where((r) => r['fieldId'] == widget.fieldId)
        .toList();
    final fertilizer = (await RecordStore.loadFertilizer())
        .where((r) => r['fieldId'] == widget.fieldId)
        .toList();
    final irrigation = (await RecordStore.loadIrrigation())
        .where((r) => r['fieldId'] == widget.fieldId)
        .toList();
    final harvests = (await SaleStore.loadHarvests())
        .where((r) => r['fieldId'] == widget.fieldId)
        .toList();

    final manualExpenses = (await ExpenseStore.loadExpenses())
        .where((e) => (e['fieldName'] ?? '') == fieldName)
        .toList();

    final spent = _sumList(sowing, 'cost') +
        _sumList(fertilizer, 'cost') +
        _sumList(irrigation, 'cost') +
        _sumList(harvests, 'labourCost') +
        _sumList(manualExpenses, 'amount');

    // Hired labour for this field (Labour module), matched by field name.
    final labour = (await LabourStore.load())
        .where((r) => r.fieldName == fieldName)
        .toList();
    final spentWithLabour =
        spent + labour.fold<double>(0, (sum, r) => sum + r.amount);

    final totalArea = fields.fold<double>(
        0, (sum, f) => sum + Units.toAcres(((f['area'] ?? 0) as num).toDouble(),
            (f['unit'] ?? 'Acres').toString()));
    final fieldAcres = Units.toAcres(
        fieldArea, (field['unit'] ?? 'Acres').toString());
    final user = await UserStore.getCurrentUser();
    final land = ((user?['landAcres'] ?? 0) as num).toDouble();
    final seasonBudget = await BudgetStore.effectiveBudget(land);
    final budget =
        totalArea > 0 ? seasonBudget * (fieldAcres / totalArea) : 0.0;

    if (!mounted) return;
    setState(() {
      _field = field;
      _sowing = sowing;
      _fertilizer = fertilizer;
      _irrigation = irrigation;
      _harvests = harvests;
      _manualExpenses = manualExpenses;
      _spentSoFar = spentWithLabour;
      _budget = budget;
      _loading = false;
    });
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete field?'),
        content: const Text(
          'This removes the field. Its records and expenses stay in the '
          'relevant modules.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Color(0xFFB4543C))),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    await FieldStore.deleteField(widget.fieldId);
    if (!mounted) return;
    context.pop();
  }

  Future<void> _edit() async {
    await context.push('/fields/edit/${widget.fieldId}');
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final field = _field;
    if (field == null) {
      return Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(backgroundColor: _bg, elevation: 0, foregroundColor: _text,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => context.pop(),
          ),
        ),
        body: const Center(child: Text('Field not found')),
      );
    }

    final name = (field['name'] ?? 'Field').toString();
    final location = (field['location'] ?? '').toString();
    final area = (field['area'] ?? 0).toString();
    final unit = (field['unit'] ?? 'Acres').toString();
    final soilType = (field['soilType'] ?? '').toString();
    final crop = (field['crop'] ?? '').toString();
    final variety = (field['variety'] ?? '').toString();
    final status = (field['status'] ?? 'Growing').toString();
    final daysTotal = ((field['daysTotal'] ?? 0) as num).toInt();
    final elapsedDays =
        DateHelpers.daysSince((field['sowingDate'] ?? '').toString());
    final storedGrown = ((field['daysGrown'] ?? 0) as num).toInt();
    final daysGrown = elapsedDays == null
        ? storedGrown
        : elapsedDays.clamp(0, daysTotal > 0 ? daysTotal : elapsedDays);
    final daysLeft = daysTotal > daysGrown ? daysTotal - daysGrown : 0;
    final fieldAcres = Units.toAcres(
        ((field['area'] ?? 0) as num).toDouble(), unit);

    final headerLine = [
      if (location.isNotEmpty) location,
      '$area $unit',
      if (soilType.isNotEmpty) soilType,
    ].join(' · ');

    final t = AppStrings.of(context);

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: _bg,
        body: NestedScrollView(
          headerSliverBuilder: (_, __) => [
            SliverAppBar(
              pinned: true,
              expandedHeight: 196,
              backgroundColor: _forest,
              foregroundColor: Colors.white,
              surfaceTintColor: Colors.transparent,
              iconTheme: const IconThemeData(color: Colors.white),
              actionsIconTheme: const IconThemeData(color: Colors.white),
              actions: [
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined, color: _primary),
                  onPressed: _edit,
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: _confirmDelete,
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(gradient: LinearGradient(colors:[_forest,_primary], begin: Alignment.topLeft, end: Alignment.bottomRight)),
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.xl,
                    0,
                    AppSpacing.xl,
                    AppSpacing.lg,
                  ),
                  alignment: AlignmentDirectional.bottomStart,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        headerLine,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                        ),
                        child: Text(
                          '$crop${variety.isNotEmpty ? ' ($variety)' : ''} · $status',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(48),
                child: Container(
                  color: _card,
                  child: TabBar(
                    isScrollable: true,
                    labelColor: _primary,
                    unselectedLabelColor: _muted,
                    indicatorColor: _primary,
                    indicatorWeight: 2.5,
                    labelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                    unselectedLabelStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                    tabAlignment: TabAlignment.start,
                    tabs: [
                      Tab(text: t.t('tab_overview')),
                      Tab(text: t.t('tab_activities')),
                      Tab(text: t.t('tab_expenses')),
                      Tab(text: t.t('tab_harvest')),
                      Tab(text: t.t('tab_notes')),
                    ],
                  ),
                ),
              ),
            ),
          ],
          body: TabBarView(
            children: [
              _overviewTab(field, daysGrown, daysLeft, fieldAcres, t),
              _activitiesTab(t),
              _expensesTab(t),
              _harvestTab(t),
              _notesTab(field, t),
            ],
          ),
        ),
      ),
    );
  }

  // ================= OVERVIEW =================
  Widget _overviewTab(
    Map<String, dynamic> field,
    int daysGrown,
    int daysLeft,
    double fieldAcres,
    AppStrings t,
  ) {
    final perAcre = fieldAcres > 0 ? _spentSoFar / fieldAcres : 0.0;
    final progress =
        _budget > 0 ? (_spentSoFar / _budget).clamp(0.0, 1.0) : 0.0;
    final percentUsed = (progress * 100).round();

    final season = (field['season'] ?? '').toString();
    final sowingDate = (field['sowingDate'] ?? '').toString();
    final expectedHarvest = (field['expectedHarvest'] ?? '').toString();
    final waterSource = (field['waterSource'] ?? '').toString();
    final latitude = (field['latitude'] as num?)?.toDouble();
    final longitude = (field['longitude'] as num?)?.toDouble();

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Row(
          children: [
            Expanded(
              child: _statBox(value: '$daysGrown', label: t.t('days_grown')),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statBox(value: '$daysLeft', label: t.t('days_left')),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statBox(
                value: '${_irrigation.length}',
                label: t.t('irrigations'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),

        _infoCard(t.t('field_info'), [
          _infoRow(Icons.calendar_month_outlined, t.t('season'), season),
          _infoRow(Icons.agriculture_outlined, t.t('sowing_date'), sowingDate),
          _infoRow(Icons.event_available_outlined, t.t('expected_harvest'),
              expectedHarvest),
          _infoRow(Icons.water_drop_outlined, t.t('water_source'), waterSource),
        ]),
        const SizedBox(height: AppSpacing.xl),

        Text(t.t('crop_timeline'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _text)),
        const SizedBox(height: AppSpacing.md),
        if (_timelineRows().isEmpty)
          Text(t.t('no_records_field'), style: const TextStyle(fontSize: 13, color: _muted))
        else
          ...List.generate(_timelineRows().length, (i) {
            return _timelineItem(
              _timelineRows()[i],
              isLast: i == _timelineRows().length - 1,
            );
          }),
        const SizedBox(height: AppSpacing.xl),

        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(20), border: Border.all(color: _border), boxShadow: [BoxShadow(color: _forest.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0,6))]),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    t.t('spent_so_far'),
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                  Text(
                    'Rs ${_fmt(perAcre)} / ${t.t('acre')}',
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Rs ${_fmt(_spentSoFar)}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFFB4543C)),
              ),
              const SizedBox(height: 4),
              Text(
                _budget > 0
                    ? '$percentUsed${t.t('percent_of_budget')}'
                    : t.t('no_season_budget'),
                style: const TextStyle(fontSize: 12, color: _muted),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: const Color(0xFFE8EEE5),
                  valueColor: AlwaysStoppedAnimation(
                    percentUsed > 80 ? const Color(0xFFB4543C) : _gold,
                  ),
                ),
              ),
            ],
          ),
        ),

        if (latitude != null && longitude != null) ...[
          const SizedBox(height: AppSpacing.xl),
          Text(t.t('field_map'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _text)),
          const SizedBox(height: 8),
          FieldMapView(lat: latitude, lon: longitude),
        ],
        const SizedBox(height: 24),
      ],
    );
  }

  List<Map<String, dynamic>> _timelineRows() {
    return <Map<String, dynamic>>[
      for (final r in _sowing)
        {
          'title': 'Sowing · ${r['crop'] ?? ''}',
          'date': r['date'] ?? '',
          'done': true,
        },
      for (final r in _fertilizer)
        {
          'title': 'Fertilizer · ${r['product'] ?? ''}',
          'date': r['date'] ?? '',
          'done': true,
        },
      for (int i = 0; i < _irrigation.length; i++)
        {
          'title': 'Irrigation #${i + 1}',
          'date': _irrigation[i]['date'] ?? '',
          'done': true,
        },
      for (final r in _harvests)
        {
          'title': 'Harvest · ${r['crop'] ?? ''}',
          'date': r['date'] ?? '',
          'done': true,
        },
    ];
  }

  // ================= ACTIVITIES =================
  Widget _activitiesTab(AppStrings t) {
    final rows = <Map<String, dynamic>>[
      for (final r in _sowing)
        {
          'icon': Icons.agriculture_outlined,
          'title': 'Sowing · ${r['crop'] ?? ''} ${r['variety'] ?? ''}'.trim(),
          'date': r['date'] ?? '',
          'cost': (r['cost'] ?? 0),
          'kind': 'sowing',
          'id': r['id'],
        },
      for (final r in _fertilizer)
        {
          'icon': Icons.science_outlined,
          'title': 'Fertilizer · ${r['product'] ?? ''}',
          'date': r['date'] ?? '',
          'cost': (r['cost'] ?? 0),
          'kind': 'fertilizer',
          'id': r['id'],
        },
      for (int i = 0; i < _irrigation.length; i++)
        {
          'icon': Icons.water_drop_outlined,
          'title': 'Irrigation #${i + 1} · ${_irrigation[i]['source'] ?? ''}',
          'date': _irrigation[i]['date'] ?? '',
          'cost': (_irrigation[i]['cost'] ?? 0),
          'kind': 'irrigation',
          'id': _irrigation[i]['id'],
        },
    ]..sort((a, b) {
        final da = DateHelpers.parse(a['date']) ?? DateTime(2000);
        final db = DateHelpers.parse(b['date']) ?? DateTime(2000);
        return db.compareTo(da);
      });

    if (rows.isEmpty) return _emptyTab(t.t('no_activities'), Icons.list_alt);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _addButtons(t),
        const SizedBox(height: AppSpacing.md),
        ...rows.map((r) => _recordTile(
              icon: r['icon'] as IconData,
              title: r['title'] as String,
              date: r['date'] as String,
              cost: (r['cost'] as num).toDouble(),
              onDelete: () => _deleteRecord(r['kind'] as String, r['id']),
            )),
      ],
    );
  }

  Widget _addButtons(AppStrings t) {
    return Row(
      children: [
        Expanded(
          child: _smallAction(
            icon: Icons.agriculture_outlined,
            label: t.t('action_sowing'),
            onTap: () async {
              await context.push('/records/sowing/add');
              await _load();
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _smallAction(
            icon: Icons.science_outlined,
            label: t.t('action_fertilizer'),
            onTap: () async {
              await context.push('/records/fertilizer/add');
              await _load();
            },
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _smallAction(
            icon: Icons.water_drop_outlined,
            label: t.t('action_irrigation'),
            onTap: () async {
              await context.push('/records/irrigation/add');
              await _load();
            },
          ),
        ),
      ],
    );
  }

  // ================= EXPENSES =================
  Widget _expensesTab(AppStrings t) {
    if (_manualExpenses.isEmpty) {
      return _emptyTab(t.t('no_expenses'), Icons.receipt_long_outlined);
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: _fresh.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                t.t('total_spent'),
                style: const TextStyle(fontSize: 12, color: _muted),
              ),
              const SizedBox(height: 4),
              Text(
                'Rs ${_fmt(_spentSoFar)}',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: Color(0xFFB4543C)),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        ..._manualExpenses.map((e) => _recordTile(
              icon: Icons.receipt_long_outlined,
              title: (e['category'] ?? 'Expense').toString(),
              subtitle: (e['note'] ?? '').toString(),
              date: (e['date'] ?? '').toString(),
              cost: ((e['amount'] ?? 0) as num).toDouble(),
              onDelete: () => _deleteRecord('expense', (e['id'] ?? '').toString()),
            )),
      ],
    );
  }

  // ================= HARVEST =================
  Widget _harvestTab(AppStrings t) {
    if (_harvests.isEmpty) {
      return _emptyTab(t.t('no_harvests'), Icons.grass_outlined);
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        _smallAction(
          icon: Icons.add,
          label: t.t('add_harvest'),
          onTap: () async {
            await context.push('/harvest/add');
            await _load();
          },
        ),
        const SizedBox(height: AppSpacing.md),
        ..._harvests.map((h) {
          final yieldStr = '${h['totalYield'] ?? 0} ${h['unit'] ?? 'Maund'}';
          return _recordTile(
            icon: Icons.grass_outlined,
            title: '${h['crop'] ?? ''} · $yieldStr',
            subtitle: '${t.t('moisture')}: ${h['moisture'] ?? 0}% · '
                '${h['storagePlace'] ?? ''}',
            date: (h['date'] ?? '').toString(),
            cost: ((h['labourCost'] ?? 0) as num).toDouble(),
            onDelete: () => _deleteRecord('harvest', (h['id'] ?? '').toString()),
          );
        }),
      ],
    );
  }

  // ================= NOTES & PHOTOS =================
  Widget _notesTab(Map<String, dynamic> field, AppStrings t) {
    final notes = (field['notes'] ?? '').toString();
    final photoPath = (field['photoPath'] ?? '').toString();
    final hasPhoto = photoPath.isNotEmpty;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Text(t.t('notes'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _text)),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(20), border: Border.all(color: _border), boxShadow: [BoxShadow(color: _forest.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0,6))]),
          child: Text(
            notes.isEmpty ? t.t('no_notes') : notes,
            style: TextStyle(
              fontSize: 14,
              color: notes.isEmpty ? _muted : _text,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Text(t.t('photos'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: _text)),
        const SizedBox(height: 8),
        if (hasPhoto)
          GestureDetector(
            onTap: () => _viewPhoto(photoPath),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              child: Image(
                image: CloudImageStore.provider(photoPath),
                height: 200,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          )
        else
          Container(
            height: 120,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _fresh.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Text(
              t.t('no_photo'),
              style: const TextStyle(color: _muted, fontSize: 13),
            ),
          ),
        const SizedBox(height: AppSpacing.lg),
        OutlinedButton.icon(
          onPressed: _edit,
          icon: const Icon(Icons.edit_outlined, color: _primary),
          label: Text(t.t('edit_field'), style: const TextStyle(color: _primary, fontWeight: FontWeight.w700)),
        ),
      ],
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

  // ================= SHARED SECTIONS =================
  Future<void> _deleteRecord(String kind, dynamic id) async {
    final idStr = id.toString();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete this record?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Color(0xFFB4543C))),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    switch (kind) {
      case 'sowing':
        await RecordStore.deleteSowing(idStr);
        break;
      case 'fertilizer':
        await RecordStore.deleteFertilizer(idStr);
        break;
      case 'irrigation':
        await RecordStore.deleteIrrigation(idStr);
        break;
      case 'harvest':
        await SaleStore.deleteHarvest(idStr);
        break;
      case 'expense':
        await ExpenseStore.deleteExpense(idStr);
        break;
    }
    await _load();
  }

  Widget _emptyTab(String message, IconData icon) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: _muted.withValues(alpha: 0.7)),
          const SizedBox(height: AppSpacing.md),
          Text(
            message,
            style: const TextStyle(fontSize: 14, color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _smallAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: _primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: _primary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _primary),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _recordTile({
    required IconData icon,
    required String title,
    String? subtitle,
    required String date,
    required double cost,
    required VoidCallback onDelete,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(20), border: Border.all(color: _border), boxShadow: [BoxShadow(color: _forest.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0,6))]),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: _fresh.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: Icon(icon, color: _primary, size: 20),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _text),
                ),
                if (subtitle != null && subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 11, color: _muted),
                  ),
                Text(
                  date,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
              ],
            ),
          ),
          if (cost > 0)
            Text(
              'Rs ${_fmt(cost)}',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Color(0xFFB4543C)),
            ),
          IconButton(
            icon: Icon(Icons.delete_outline, size: 18, color: _muted.withValues(alpha: 0.8)),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }

  Widget _statBox({required String value, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(20), border: Border.all(color: _border), boxShadow: [BoxShadow(color: _forest.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0,6))]),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: _primary),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _infoCard(String title, List<Widget> rows) {
    final visible = rows.where((r) => r is! SizedBox).toList();
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(color: _card, borderRadius: BorderRadius.circular(20), border: Border.all(color: _border), boxShadow: [BoxShadow(color: _forest.withValues(alpha: 0.05), blurRadius: 14, offset: const Offset(0,6))]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 10),
          ...visible,
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: _primary),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: _muted),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _text),
          ),
        ],
      ),
    );
  }

  Widget _timelineItem(Map<String, dynamic> item, {required bool isLast}) {
    final done = item['done'] == true;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: done ? _primary : _card,
                  border: Border.all(
                    color: done ? _primary : _border,
                    width: 2,
                  ),
                ),
                child: done
                    ? const Icon(Icons.check, size: 12, color: Colors.white)
                    : null,
              ),
              if (!isLast)
                Expanded(child: Container(width: 2, color: _border)),
            ],
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item['title'] as String,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: done ? _text : _muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item['date'] as String,
                    style: TextStyle(
                      fontSize: 12,
                      color: done ? _muted : _gold,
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
