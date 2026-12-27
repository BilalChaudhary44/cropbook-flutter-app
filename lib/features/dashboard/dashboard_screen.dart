import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../app/app_theme.dart';
import '../../core/data/tips.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/analytics_store.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/weather_store.dart';
import '../../core/utils/weather_service.dart';
import '../../core/utils/units.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/income_expense_chart.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/stat_tile.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/utils/user_store.dart';
import '../../core/utils/expense_store.dart';
import '../../core/utils/budget_store.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/reminder_scheduler.dart';
import '../../core/utils/reminder_store.dart';
import '../../core/utils/water_turn_store.dart';
import '../../core/utils/sale_store.dart';
import '../../core/utils/season_store.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic>? _user;
  bool _loading = true;
  double _budget = 0;
  double _totalExpense = 0;
  double _totalIncome = 0;
  double _profit = 0;
  Season? _season;
  double _totalArea = 0;
  int _fieldsCount = 0;
  int _cropsCount = 0;
  int _harvestCount = 0;
  List<Map<String, dynamic>> _tasks = [];
  List<MonthTotals> _months = [];
  int _unreadReminders = 0;

  Map<String, dynamic>? _weather;
  String _weatherCity = '';

  @override
  void initState() {
    super.initState();
    _loadAll();
    _loadWeather();
  }

  Future<void> _loadAll() async {
    final u = await UserStore.getCurrentUser();
    if (u == null) {
      if (!mounted) return;
      context.go('/login');
      return;
    }

    final land = ((u['landAcres'] ?? 0) as num).toDouble();
    final results = await Future.wait<Object?>([
      BudgetStore.effectiveBudget(land),
      SeasonStore.current(),
      FieldStore.loadFields(),
      SaleStore.loadHarvests(),
      ReminderStore.sorted(),
      WaterTurnStore.upcoming(),
    ]);
    final budget = results[0] as double;
    final season = results[1] as Season?;
    final fields = (results[2] as List).cast<Map<String, dynamic>>();
    final harvests = (results[3] as List).cast<Map<String, dynamic>>();
    final reminders = results[4] as List<Reminder>;
    final waterTurns = results[5] as List<WaterTurn>;

    double expense;
    double income;
    List<MonthTotals> months;
    if (season == null) {
      final finance = await Future.wait<Object?>([
        ExpenseStore.totalExpense(),
        ExpenseStore.totalIncome(),
        AnalyticsStore.monthlyTotals(months: 6),
      ]);
      expense = finance[0] as double;
      income = finance[1] as double;
      months = (finance[2] as List).cast<MonthTotals>();
    } else {
      final seasonReport = await AnalyticsStore.periodReport(
        from: season.start,
        to: season.end,
      );
      expense = seasonReport.expense;
      income = seasonReport.income;
      months = seasonReport.months;
    }

    double totalArea = 0;
    for (final f in fields) {
      totalArea += Units.toAcres(
        ((f['area'] ?? 0) as num).toDouble(),
        (f['unit'] ?? 'Acres').toString(),
      );
    }

    final crops = fields
        .map((f) => (f['crop'] ?? '').toString())
        .where((c) => c.isNotEmpty)
        .toSet();

    if (!mounted) return;
    final t = AppStrings.of(context);
    final tasks = _buildUpcoming(fields, reminders, waterTurns, t);

    setState(() {
      _user = u;
      _budget = budget;
      _season = season;
      _totalExpense = expense;
      _totalIncome = income;
      _profit = income - expense;
      _totalArea = totalArea;
      _fieldsCount = fields.length;
      _cropsCount = crops.length;
      _harvestCount = harvests.length;
      _months = months;
      _tasks = tasks;
      _unreadReminders = reminders.where((r) => !r.read).length;
      _loading = false;
    });
  }

  /// Work due in the next 7 days: harvests, scheduled water turns and reminders.
  List<Map<String, dynamic>> _buildUpcoming(
    List<Map<String, dynamic>> fields,
    List<Reminder> reminders,
    List<WaterTurn> waterTurns,
    AppStrings t,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final in7 = today.add(const Duration(days: 7));
    final tasks = <Map<String, dynamic>>[];

    for (final f in fields) {
      final name = (f['name'] ?? 'Field').toString();
      final crop = (f['crop'] ?? '').toString();

      final expected = DateHelpers.parse(f['expectedHarvest']);
      if (expected != null &&
          !expected.isBefore(today) &&
          !expected.isAfter(in7)) {
        tasks.add({
          'title': 'Harvest $name – $crop',
          'subtitle': 'Expected ${f['expectedHarvest']}',
          'due': expected,
          'icon': Icons.grass_outlined,
          'tint': AppTheme.primary,
          'kind': 'harvest',
          'done': false,
        });
      } else if ((f['status'] ?? '') == 'Harvest soon') {
        tasks.add({
          'title': 'Harvest $name – $crop',
          'subtitle': 'Field marked "Harvest soon"',
          'due': in7,
          'icon': Icons.grass_outlined,
          'tint': AppTheme.primary,
          'kind': 'harvest',
          'done': false,
        });
      }
    }

    for (final turn in waterTurns) {
      final day = turn.day;
      if (day == null) continue;
      final hour = int.tryParse(turn.startTime.split(':').first) ?? 0;
      tasks.add({
        'title': '${turn.fieldName} · ${turn.startTime}',
        'subtitle': '${t.t('water_turns')} · ${turn.source}',
        'due': DateTime(day.year, day.month, day.day, hour),
        'icon': Icons.water_drop_outlined,
        'tint': AppTheme.blue,
        'kind': 'water',
        'id': turn.id,
        'done': false,
      });
    }

    final dayEnd = in7.add(const Duration(days: 1));
    for (final r in reminders) {
      if (r.done || !r.due.isBefore(dayEnd)) continue;
      tasks.add({
        'title': r.title,
        'subtitle': '${t.t('reminders')} · ${_dueLabel(r.due, t)}',
        'due': r.due,
        'icon': _reminderIcon(r.type),
        'tint': _reminderTint(r.type),
        'kind': 'reminder',
        'id': r.id,
        'done': r.done,
      });
    }

    tasks.sort((a, b) => (a['due'] as DateTime).compareTo(b['due'] as DateTime));
    return tasks;
  }

  String _dueLabel(DateTime due, AppStrings t) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(due.year, due.month, due.day);
    final diff = day.difference(today).inDays;
    if (diff == 0) return t.t('today');
    try {
      return DateFormat.yMMMd(t.locale.languageCode).format(due);
    } catch (_) {
      return DateHelpers.format(due);
    }
  }

  IconData _reminderIcon(String type) {
    switch (type) {
      case 'irrigation':
        return Icons.water_drop_outlined;
      case 'fertilizer':
        return Icons.science_outlined;
      case 'spray':
        return Icons.local_pharmacy_outlined;
      case 'harvest':
        return Icons.grass_outlined;
      case 'payment':
        return Icons.payments_outlined;
      default:
        return Icons.notifications_none;
    }
  }

  Color _reminderTint(String type) {
    if (type == 'irrigation') return AppTheme.blue;
    if (type == 'fertilizer' || type == 'spray' || type == 'payment') {
      return AppTheme.amber;
    }
    return AppTheme.primary;
  }

  Future<void> _loadWeather() async {
    try {
      final loc = await WeatherStore.loadLocation();
      if (loc == null) return;
      final current = await WeatherService.current(
        lat: loc['lat'] as double,
        lon: loc['lon'] as double,
      );
      if (!mounted) return;
      setState(() {
        _weather = current;
        _weatherCity = (loc['city'] ?? '') as String;
      });
    } catch (_) {
      // Offline or API error: leave the card in its "offline" state.
    }
  }

  Future<void> _refresh() async {
    await _loadAll();
    await _loadWeather();
  }

  Future<void> _toggleTask(int index) async {
    final task = _tasks[index];
    final done = task['done'] as bool;
    setState(() => _tasks[index]['done'] = !done);
    final id = task['id'] as String?;
    if (id == null) return;
    if (task['kind'] == 'reminder') {
      await ReminderStore.toggleDone(id);
      for (final r in await ReminderStore.load()) {
        if (r.id != id) continue;
        if (r.done) {
          await ReminderScheduler.cancel(r);
        } else {
          await ReminderScheduler.schedule(r);
        }
      }
    } else if (task['kind'] == 'water') {
      await WaterTurnStore.setStatus(id, done ? 'Scheduled' : 'Done');
    }
  }

  void _showActivitySheet() {
    final t = AppStrings.of(context);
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
            _activityTile(
              icon: Icons.eco_outlined,
              label: t.t('action_sowing'),
              onTap: () async {
                Navigator.pop(context);
                await context.push('/records/sowing/add');
                _refresh();
              },
            ),
            _activityTile(
              icon: Icons.science_outlined,
              label: t.t('action_fertilizer'),
              onTap: () async {
                Navigator.pop(context);
                await context.push('/records/fertilizer/add');
                _refresh();
              },
            ),
            _activityTile(
              icon: Icons.water_drop_outlined,
              label: t.t('action_irrigation'),
              onTap: () async {
                Navigator.pop(context);
                await context.push('/records/irrigation/add');
                _refresh();
              },
            ),
            const SizedBox(height: AppSpacing.md),
          ],
        ),
      ),
    );
  }

  Widget _activityTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppTheme.softAccent(context, AppTheme.lightGreen),
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Icon(icon, size: 20, color: AppTheme.onSoftAccent(context)),
      ),
      title: Text(label),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  String _fmt(num n) {
    final neg = n < 0;
    final s = n.abs().toStringAsFixed(0);
    if (s.length <= 3) return '${neg ? '-' : ''}$s';
    final last3 = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final b = StringBuffer();
    for (int i = 0; i < rest.length; i++) {
      if (i > 0 && (rest.length - i) % 2 == 0) b.write(',');
      b.write(rest[i]);
    }
    return '${neg ? '-' : ''}$b,$last3';
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_user == null) {
      return const Scaffold(body: Center(child: Text('Please log in')));
    }

    final name = _user!['fullName'] ?? 'Farmer';
    final farmName = _user!['farmName'] ?? 'Farm';
    final location = _user!['location'] ?? '';
    final land = ((_user!['landAcres'] ?? 0) as num).toString();
    final t = AppStrings.of(context);
    final today = DateHelpers.pretty(
      DateTime.now(),
      locale: t.locale.languageCode,
    );

    final remaining = _budget - _totalExpense;
    final progress =
        _budget > 0 ? (_totalExpense / _budget).clamp(0.0, 1.0) : 0.0;
    final percentUsed = (progress * 100).round();
    final tip = Tips.today();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          color: AppTheme.primary,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _hero(
                  t: t,
                  name: name,
                  farmName: farmName,
                  location: location,
                  today: today,
                  remaining: remaining,
                  progress: progress,
                  percentUsed: percentUsed,
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacing.lg,
                    AppSpacing.xxxl + AppSpacing.md,
                    AppSpacing.lg,
                    100,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SectionHeader(title: t.t('quick_actions')),
                      _quickActionsGrid(t),
                      const SizedBox(height: AppSpacing.xl),
                      SectionHeader(
                        title: t.t('overview'),
                        subtitle: '${t.t('total_land')}: $land ${t.t('acres')}',
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: StatTile(
                              icon: Icons.grass_outlined,
                              label: t.t('fields'),
                              value: '$_fieldsCount',
                              onTap: () async {
                                await context.push('/fields');
                                _refresh();
                              },
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: StatTile(
                              icon: Icons.eco_outlined,
                              label: t.t('crops'),
                              value: '$_cropsCount',
                              onTap: () => context.push('/crops'),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: StatTile(
                              icon: Icons.square_foot_outlined,
                              label: t.t('total_area'),
                              value: _totalArea.toStringAsFixed(
                                _totalArea % 1 == 0 ? 0 : 1,
                              ),
                              valueColor: AppTheme.blue,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: StatTile(
                              icon: Icons.agriculture_outlined,
                              label: t.t('harvest'),
                              value: '$_harvestCount',
                              valueColor: AppTheme.amber,
                              onTap: () => context.push('/harvests'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      _weatherCard(t),
                      const SizedBox(height: AppSpacing.md),
                      _tipCard(t, tip),
                      const SizedBox(height: AppSpacing.xl),
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.lg),
                        decoration: AppTheme.cardDecoration(context),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.t('monthly_chart'),
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            IncomeExpenseChart(months: _months),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      SectionHeader(
                        title: t.t('upcoming_tasks'),
                        action: Text(
                          '${_tasks.where((item) => item['done'] == true).length}'
                          '/${_tasks.length} ${t.t('tasks_done')}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      if (_tasks.isEmpty)
                        EmptyState(
                          icon: Icons.task_alt_outlined,
                          title: t.t('no_upcoming'),
                          padding: const EdgeInsets.symmetric(
                            vertical: AppSpacing.xl,
                          ),
                        )
                      else
                        ...List.generate(_tasks.length, (i) {
                          final task = _tasks[i];
                          return Padding(
                            padding:
                                const EdgeInsets.only(bottom: AppSpacing.sm),
                            child: _TaskCard(
                              title: task['title'] as String,
                              subtitle: task['subtitle'] as String,
                              icon: task['icon'] as IconData,
                              tint: task['tint'] as Color,
                              done: task['done'] as bool,
                              onTap: () => _toggleTask(i),
                            ),
                          );
                        }),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 0),
    );
  }

  Widget _hero({
    required AppStrings t,
    required String name,
    required String farmName,
    required String location,
    required String today,
    required double remaining,
    required double progress,
    required int percentUsed,
  }) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          clipBehavior: Clip.antiAlias,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.primary, AppTheme.darkGreen],
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
            ),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
          ),
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xxl + AppSpacing.lg,
          ),
          child: Stack(
            children: [
              PositionedDirectional(top: -72, end: -48, child: _glow(190)),
              PositionedDirectional(bottom: -70, start: -40, child: _glow(150)),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              t.t('greeting'),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              today,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: t.t('search_title'),
                        onPressed: () => context.push('/search'),
                        icon: const Icon(Icons.search, color: Colors.white),
                      ),
                      IconButton(
                        onPressed: () async {
                          await context.push('/reminders');
                          _loadAll();
                        },
                        icon: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            const Icon(
                              Icons.notifications_outlined,
                              color: Colors.white,
                            ),
                            if (_unreadReminders > 0)
                              PositionedDirectional(
                                end: -2,
                                top: -2,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(
                                    color: AppTheme.amber,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: Text(
                                    '$_unreadReminders',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const ProfileAvatar(size: 40, editable: true),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(
                    t.t('season_profit'),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rs ${_fmt(_profit)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _season == null
                        ? '$farmName · $location'
                        : '${_season!.name} · $location',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(
                        child: _heroPill(
                          icon: Icons.arrow_upward,
                          iconColor: AppColors.darkPrimary,
                          label: t.t('income'),
                          value: 'Rs ${_fmt(_totalIncome)}',
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _heroPill(
                          icon: Icons.arrow_downward,
                          iconColor: const Color(0xFFFFB4A2),
                          label: t.t('expense'),
                          value: 'Rs ${_fmt(_totalExpense)}',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        PositionedDirectional(
          start: AppSpacing.lg,
          end: AppSpacing.lg,
          bottom: -32,
          child: _budgetCard(t, remaining, progress, percentUsed),
        ),
      ],
    );
  }

  Widget _glow(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.06),
      ),
    );
  }

  Widget _heroPill({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 10.5, color: Colors.white70),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _budgetCard(
    AppStrings t,
    double remaining,
    double progress,
    int percentUsed,
  ) {
    final over = percentUsed > 80;
    return GestureDetector(
      onTap: () async {
        await context.push('/budget/set');
        _refresh();
      },
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: AppTheme.cardDecoration(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.t('season_budget'),
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _budget > 0
                        ? AppTheme.softAccent(
                            context,
                            over ? AppTheme.red : AppTheme.primary,
                          )
                        : AppTheme.softAccent(context, AppTheme.amber),
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    _budget > 0
                        ? '$percentUsed${t.t('percent_used')}'
                        : 'Tap to set',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _budget > 0
                          ? (over ? AppTheme.red : AppTheme.primary)
                          : AppTheme.amber,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              _budget > 0
                  ? 'Rs ${_fmt(remaining)} ${t.t('budget_remaining')}'
                  : 'Rs 0',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppTheme.textPrimary(context),
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              _budget > 0
                  ? 'Rs ${_fmt(_budget)} ${t.t('budget_total')}'
                  : t.t('budget_tap_set'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (_budget > 0) ...[
              const SizedBox(height: AppSpacing.md),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: AppTheme.surfaceAlt(context),
                  valueColor: AlwaysStoppedAnimation(
                    over ? AppTheme.red : AppTheme.primary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _quickActionsGrid(AppStrings t) {
    final actions = <Map<String, dynamic>>[
      {
        'icon': Icons.receipt_long_outlined,
        'label': t.t('add_expense'),
        'tint': AppTheme.amber,
        'onTap': () async {
          await context.push('/expenses/add');
          _refresh();
        },
      },
      {
        'icon': Icons.assignment_outlined,
        'label': t.t('action_activity'),
        'tint': AppTheme.primary,
        'onTap': _showActivitySheet,
      },
      {
        'icon': Icons.grass_outlined,
        'label': t.t('action_harvest'),
        'tint': AppTheme.amber,
        'onTap': () async {
          await context.push('/harvest/add');
          _refresh();
        },
      },
      {
        'icon': Icons.add_circle_outlined,
        'label': t.t('action_field'),
        'tint': AppTheme.primary,
        'onTap': () async {
          await context.push('/fields/add');
          _refresh();
        },
      },
      {
        'icon': Icons.list_alt_outlined,
        'label': t.t('activities_hub'),
        'tint': AppTheme.primary,
        'onTap': () async {
          await context.push('/activities');
          _refresh();
        },
      },
      {
        'icon': Icons.eco_outlined,
        'label': t.t('leaf_scan'),
        'tint': AppTheme.blue,
        'onTap': () async {
          await context.push('/leaf-scan');
          _refresh();
        },
      },
    ];

    return Container(
      decoration: AppTheme.cardDecoration(context),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _actionCell(actions[0])),
              const VerticalDivider(width: 1, thickness: 0.8),
              Expanded(child: _actionCell(actions[1])),
              const VerticalDivider(width: 1, thickness: 0.8),
              Expanded(child: _actionCell(actions[2])),
            ],
          ),
          const Divider(height: 1, thickness: 0.8),
          Row(
            children: [
              Expanded(child: _actionCell(actions[3])),
              const VerticalDivider(width: 1, thickness: 0.8),
              Expanded(child: _actionCell(actions[4])),
              const VerticalDivider(width: 1, thickness: 0.8),
              Expanded(child: _actionCell(actions[5])),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionCell(Map<String, dynamic> action) {
    final icon = action['icon'] as IconData;
    final label = action['label'] as String;
    final tint = action['tint'] as Color;
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: action['onTap'] as VoidCallback,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.softAccent(context, tint),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Icon(icon, size: 21, color: tint),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppTheme.textPrimary(context),
                      ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _weatherCard(AppStrings t) {
    final hasWeather = _weather != null;
    final temp = (_weather?['temperature_2m'] ?? 0).round();
    final code = (_weather?['weather_code'] ?? 0).round();
    final desc = WeatherService.describe(code);
    final caption = AppTheme.isDark(context)
        ? AppColors.darkPrimary
        : AppTheme.blue;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.push('/weather'),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppTheme.softAccent(context, AppTheme.blue),
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppTheme.blue.withValues(alpha: 0.18)),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.surface(context),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _weatherIcon(hasWeather ? code : -1),
                  size: 26,
                  color: AppTheme.blue,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasWeather
                          ? '${t.t('weather_now')} · '
                              '${_weatherCity.isEmpty ? '' : _weatherCity}'
                          : t.t('weather_now'),
                      style: TextStyle(
                        fontSize: 12,
                        color: caption,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      hasWeather
                          ? '$temp°C · ${desc['text']}'
                          : t.t('weather_offline'),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(color: AppTheme.textPrimary(context)),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: caption),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tipCard(AppStrings t, FarmTip tip) {
    return GestureDetector(
      onTap: () => context.push('/tips'),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppTheme.softAccent(context, AppTheme.lightGreen),
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppTheme.surface(context),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.lightbulb_outline,
                    size: 19,
                    color: AppTheme.amber,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    t.t('tip_of_day'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: AppTheme.onSoftAccent(context),
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              tip.titleFor(t.isUrdu),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.onSoftAccent(context),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              tip.bodyFor(t.isUrdu),
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _weatherIcon(int code) {
    if (code < 0) return Icons.wifi_off_outlined;
    if (code == 0) return Icons.wb_sunny_outlined;
    if (code <= 3) return Icons.cloud_outlined;
    if (code <= 67) return Icons.water_drop_outlined;
    if (code <= 77) return Icons.ac_unit_outlined;
    if (code <= 99) return Icons.thunderstorm_outlined;
    return Icons.cloud_outlined;
  }
}

class _TaskCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final bool done;
  final VoidCallback onTap;

  const _TaskCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: AppTheme.cardDecoration(
          context,
          color: done ? AppTheme.surfaceAlt(context) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppTheme.softAccent(context, tint),
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Center(
                child: Icon(
                  icon,
                  size: 22,
                  color: tint,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              done ? Icons.check_circle : Icons.radio_button_unchecked,
              color: done ? AppTheme.primary : AppTheme.textHint(context),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
