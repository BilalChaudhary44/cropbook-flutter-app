import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/analytics_store.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/date_helpers.dart';
import '../../core/utils/report_exporter.dart';
import '../../core/utils/season_store.dart';
import '../../core/utils/user_store.dart';
import '../../core/widgets/income_expense_chart.dart';

enum _Filter { season, year, custom }

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  _Filter _filter = _Filter.season;
  DateTime? _from;
  DateTime? _to;

  PeriodReport? _report;
  bool _loading = true;
  bool _exporting = false;
  String? _farmName;
  String? _seasonName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final user = await UserStore.getCurrentUser();
    final DateTime? from;
    final DateTime? to;
    String? seasonName;
    if (_filter == _Filter.year) {
      final now = DateTime.now();
      from = DateTime(now.year, 1, 1);
      to = DateTime(now.year, 12, 31);
    } else if (_filter == _Filter.custom) {
      from = _from;
      to = _to;
    } else {
      // "Season" follows the farmer's current season when one is set; with no
      // season it keeps the original all-time, season-to-date behaviour.
      final season = await SeasonStore.current();
      seasonName = season?.name;
      from = season?.start;
      to = season?.end;
    }

    final report = await AnalyticsStore.periodReport(from: from, to: to);
    if (!mounted) return;
    setState(() {
      _report = report;
      _farmName = (user?['farmName'] ?? '').toString();
      _seasonName = seasonName;
      _loading = false;
    });
  }

  String get _periodLabel {
    switch (_filter) {
      case _Filter.year:
        return '${DateTime.now().year}';
      case _Filter.custom:
        if (_from == null || _to == null) return '';
        return '${DateHelpers.format(_from!)} – ${DateHelpers.format(_to!)}';
      case _Filter.season:
        return _seasonName ??
            AppStrings.of(context).t('filter_season');
    }
  }

  Future<void> _selectCustom() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _from != null && _to != null
          ? DateTimeRange(start: _from!, end: _to!)
          : DateTimeRange(
              start: DateTime(now.year, 1, 1),
              end: now,
            ),
    );
    if (picked == null) return;
    setState(() {
      _filter = _Filter.custom;
      _from = picked.start;
      _to = picked.end;
    });
    _load();
  }

  Future<void> _exportPdf() async {
    final report = _report;
    if (report == null || _exporting) return;
    setState(() => _exporting = true);
    try {
      await ReportExporter.sharePdf(
        periodLabel: _periodLabel,
        income: report.income,
        expense: report.expense,
        months: report.months,
        byCrop: report.byCrop,
        farmName: _farmName,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.of(context).t('export_failed'))),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportCsv() async {
    final report = _report;
    if (report == null || _exporting) return;
    setState(() => _exporting = true);
    try {
      final path = await ReportExporter.saveCsv(
        periodLabel: _periodLabel,
        income: report.income,
        expense: report.expense,
        months: report.months,
        byCrop: report.byCrop,
        farmName: _farmName,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${AppStrings.of(context).t('report_saved')}: $path'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppStrings.of(context).t('export_failed'))),
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final report = _report!;
    final profit = report.profit;
    final profitColor = profit >= 0 ? AppTheme.darkGreen : AppTheme.red;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
        title: Text(t.t('profit_loss')),
        actions: [
          IconButton(
            tooltip: t.t('export_pdf'),
            onPressed: _exporting ? null : _exportPdf,
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
          IconButton(
            tooltip: t.t('export_csv'),
            onPressed: _exporting ? null : _exportCsv,
            icon: const Icon(Icons.table_view_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          // Period filter chips
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _chip(t.t('filter_season'), _Filter.season),
                const SizedBox(width: 8),
                _chip(t.t('filter_year'), _Filter.year),
                const SizedBox(width: 8),
                _chip(t.t('filter_custom'), _Filter.custom),
              ],
            ),
          ),
          if (_filter == _Filter.custom)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: _selectCustom,
                  icon: const Icon(Icons.date_range, size: 16),
                  label: Text(
                    (_from != null && _to != null)
                        ? _periodLabel
                        : t.t('choose_range'),
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ===== NET PROFIT CARD =====
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _filter == _Filter.season
                              ? t.t('net_profit_season')
                              : t.t('profit_loss'),
                          style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary(context)),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          CurrencyHelper.formatPkr(profit),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: profitColor,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: _miniStat(
                                label: t.t('income'),
                                value: CurrencyHelper.formatPkr(report.income),
                                color: AppTheme.darkGreen,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _miniStat(
                                label: t.t('expense'),
                                value: CurrencyHelper.formatPkr(report.expense),
                                color: AppTheme.red,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // ===== MONTHLY BAR CHART =====
                  Text(
                    t.t('monthly_income_expense'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
                    child: IncomeExpenseChart(months: report.months),
                  ),
                  const SizedBox(height: AppSpacing.xl),

                  // ===== PROFIT BY CROP =====
                  Text(
                    t.t('profit_by_crop'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (report.byCrop.isEmpty)
                    Text(
                      t.t('no_crop_records'),
                      style: TextStyle(
                          fontSize: 13, color: AppTheme.textSecondary(context)),
                    )
                  else
                    ...report.byCrop.map((c) {
                      final maxProfit = report.byCrop
                          .map((e) => e.profit.abs())
                          .fold<double>(0, (a, b) => a > b ? a : b);
                      final progress =
                          maxProfit > 0 ? (c.profit.abs() / maxProfit) : 0.0;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _cropRow(
                          c.crop,
                          c.profit,
                          progress,
                          c.profit >= 0 ? AppTheme.primary : AppTheme.red,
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
    );
  }

  Widget _chip(String label, _Filter value) {
    final selected = _filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        if (value == _Filter.custom) {
          _selectCustom();
        } else {
          setState(() => _filter = value);
          _load();
        }
      },
      selectedColor: AppTheme.primary,
      backgroundColor: Theme.of(context).cardColor,
      side: BorderSide(
        color: selected ? AppTheme.primary : AppTheme.cardBorder(context),
      ),
      labelStyle: TextStyle(
        color: selected ? Colors.white : AppTheme.textPrimary(context),
        fontSize: 12,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _miniStat({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: AppTheme.textSecondary(context)),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _cropRow(String crop, double amount, double progress, Color color) {
    return InkWell(
      onTap: () => context.push('/reports/crop/${Uri.encodeComponent(crop)}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
        SizedBox(
          width: 70,
          child: Text(
            crop,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary(context),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress.clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppTheme.surfaceAlt(context),
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          CurrencyHelper.formatPkr(amount),
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary(context),
          ),
        ),
        const Icon(Icons.chevron_right, size: 16),
          ],
        ),
      ),
    );
  }
}
