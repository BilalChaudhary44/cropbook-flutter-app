import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/currency_helper.dart';
import '../../core/utils/field_store.dart';
import '../../core/utils/analytics_store.dart';

class CropAnalyticsScreen extends StatefulWidget {
  const CropAnalyticsScreen({super.key, this.initialCrop});

  final String? initialCrop;

  @override
  State<CropAnalyticsScreen> createState() => _CropAnalyticsScreenState();
}

class _CropAnalyticsScreenState extends State<CropAnalyticsScreen> {
  List<String> _crops = [];
  String? _crop;
  CropAnalytics? _stats;
  Map<int, double> _yearlyYield = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadCrops();
  }

  Future<void> _loadCrops() async {
    final fields = await FieldStore.loadFields();
    final crops = fields
        .map((f) => (f['crop'] ?? '').toString())
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    if (!mounted) return;
    setState(() {
      _crops = crops;
      final wanted = widget.initialCrop;
      _crop = (wanted != null && crops.contains(wanted))
          ? wanted
          : (crops.isNotEmpty ? crops.first : null);
    });
    if (_crop != null) {
      await _loadStats();
    } else {
      setState(() => _loading = false);
    }
  }

  Future<void> _loadStats() async {
    final crop = _crop;
    if (crop == null) return;
    setState(() => _loading = true);
    final stats = await AnalyticsStore.cropAnalytics(crop);
    final yearly = await AnalyticsStore.yearlyYield(crop);
    if (!mounted) return;
    setState(() {
      _stats = stats;
      _yearlyYield = yearly;
      _loading = false;
    });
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
        title: Text(t.t('crop_analytics')),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _crops.isEmpty
              ? _emptyState(t)
              : _body(t),
    );
  }

  Widget _emptyState(AppStrings t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Text(
          t.t('add_field_analytics'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: AppTheme.textSecondary(context)),
        ),
      ),
    );
  }

  Widget _body(AppStrings t) {
    final s = _stats;
    final years = _yearlyYield.keys.toList()..sort();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Crop selector
          DropdownButtonFormField<String>(
            isExpanded: true,
            value: _crop,
            decoration: InputDecoration(
              labelText: t.t('crop'),
              prefixIcon: const Icon(Icons.eco_outlined),
            ),
            items: _crops
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) {
              if (v == null) return;
              setState(() => _crop = v);
              _loadStats();
            },
          ),
          const SizedBox(height: AppSpacing.xl),

          // Yield chart
          Text(
            t.t('yield_per_acre_maund'),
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
            child: years.length >= 2
                ? SizedBox(
                    height: 180,
                    child: CustomPaint(
                      painter: _LineChartPainter(
                        values: years.map((y) => _yearlyYield[y]!).toList(),
                        labels: years.map((y) => '$y').toList(),
                        labelColor: AppTheme.textPrimary(context),
                        captionColor: AppTheme.textSecondary(context),
                      ),
                      size: Size.infinite,
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: Text(
                      years.isEmpty
                          ? t.t('no_harvest_crop')
                          : t.t('one_season_recorded'),
                      style: TextStyle(
                          fontSize: 13, color: AppTheme.textSecondary(context)),
                    ),
                  ),
          ),
          const SizedBox(height: AppSpacing.xl),

          // Cost & return per acre
          Text(
            t.t('cost_return_per_acre'),
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (s == null || !s.hasData)
            Text(
              t.t('no_records_crop'),
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
            )
          else ...[
            _statRow(
              label: t.t('area'),
              value: '${s.areaAcres.toStringAsFixed(1)} acres',
              color: AppTheme.textPrimary(context),
            ),
            const SizedBox(height: 10),
            _statRow(
              label: t.t('cost_per_acre'),
              value: CurrencyHelper.formatPkr(s.costPerAcre),
              color: AppTheme.red,
            ),
            const SizedBox(height: 10),
            _statRow(
              label: t.t('income_per_acre'),
              value: CurrencyHelper.formatPkr(s.incomePerAcre),
              color: AppTheme.darkGreen,
            ),
            const SizedBox(height: 10),
            _statRow(
              label: t.t('profit_per_acre'),
              value: CurrencyHelper.formatPkr(s.profitPerAcre),
              color: s.profitPerAcre >= 0 ? AppTheme.primary : AppTheme.red,
            ),
            const SizedBox(height: AppSpacing.xl),
          ],

          // Insight (derived from real yield history)
          if (years.length >= 2)
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: AppTheme.softAccent(context, AppTheme.lightGreen),
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lightbulb_outline, size: 18, color: AppTheme.amber),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _insight(t, years),
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.4,
                        color: AppTheme.textPrimary(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  String _insight(AppStrings t, List<int> years) {
    final last = _yearlyYield[years.last]!;
    final prev = _yearlyYield[years[years.length - 2]]!;
    if (prev <= 0) return t.t('not_enough_data');
    final change = ((last - prev) / prev) * 100;
    final dir = change >= 0 ? t.t('yield_rose') : t.t('yield_fell');
    return '${_crop ?? ''} $dir ${change.abs().toStringAsFixed(1)}% '
        '${t.t('from')} ${years[years.length - 2]} ${t.t('to')} ${years.last} '
        '(${prev.toStringAsFixed(1)} → ${last.toStringAsFixed(1)} Maund/acre).';
  }

  Widget _statRow({
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary(context)),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  final List<double> values;
  final List<String> labels;
  final Color labelColor;
  final Color captionColor;

  _LineChartPainter({
    required this.values,
    required this.labels,
    required this.labelColor,
    required this.captionColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;

    final minV = values.reduce((a, b) => a < b ? a : b) - 5;
    final maxV = values.reduce((a, b) => a > b ? a : b) + 5;
    final range = (maxV - minV) == 0 ? 1 : (maxV - minV);

    final stepX = size.width / (values.length - 1);
    final stepY = size.height / range;

    final linePaint = Paint()
      ..color = AppTheme.primary
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    final dotPaint = Paint()..color = AppTheme.primary;
    final dotInner = Paint()..color = Colors.white;

    final path = Path();
    for (int i = 0; i < values.length; i++) {
      final x = i * stepX;
      final y = size.height - (values[i] - minV) * stepY;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, linePaint);

    for (int i = 0; i < values.length; i++) {
      final x = i * stepX;
      final y = size.height - (values[i] - minV) * stepY;

      canvas.drawCircle(Offset(x, y), 5, dotPaint);
      canvas.drawCircle(Offset(x, y), 2.5, dotInner);

      final tp = TextPainter(
        text: TextSpan(
          text: values[i].toStringAsFixed(0),
          style: TextStyle(
            color: labelColor,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y - 20));

      final lp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(color: captionColor, fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      lp.paint(canvas, Offset(x - lp.width / 2, size.height + 4));
    }
  }

  @override
  bool shouldRepaint(_LineChartPainter old) => false;
}
