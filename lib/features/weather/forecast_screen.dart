import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/utils/weather_store.dart';
import '../../core/utils/weather_service.dart';

class ForecastScreen extends StatefulWidget {
  const ForecastScreen({super.key});

  @override
  State<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends State<ForecastScreen> {
  List<Map<String, dynamic>> _forecast = [];
  bool _loading = true;
  String? _error;
  bool _offline = false;
  DateTime? _savedAt;

  @override
  void initState() {
    super.initState();
    _init();
  }

  /// Offline-first: show the saved forecast, refresh only when it is stale.
  Future<void> _init() async {
    final cached = await WeatherStore.loadForecast();
    if (!mounted) return;

    if (cached != null) {
      setState(() {
        _forecast = List<Map<String, dynamic>>.from(cached['days'] as List);
        _savedAt = cached['savedAt'] as DateTime?;
        _loading = false;
        _offline = false;
      });
    }

    if (WeatherStore.isFresh(cached?['savedAt'] as DateTime?)) return;
    await _load();
  }

  Future<void> _load() async {
    if (_forecast.isEmpty) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final loc = await WeatherStore.loadLocation();
      if (loc == null) throw Exception('Location not set');

      final data = await WeatherService.forecast(
        lat: loc['lat'] as double,
        lon: loc['lon'] as double,
      );

      await WeatherStore.saveForecast(data);

      if (!mounted) return;
      setState(() {
        _forecast = data;
        _savedAt = DateTime.now();
        _offline = false;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_forecast.isEmpty) {
          _error = e.toString();
        } else {
          _offline = true;
        }
      });
    }
  }

  // ===========================================================
  // HELPERS
  // ===========================================================
  String _dayName(AppStrings t, String dateStr) {
    try {
      final d = DateTime.parse(dateStr);
      const keys = [
        'day_mon',
        'day_tue',
        'day_wed',
        'day_thu',
        'day_fri',
        'day_sat',
        'day_sun',
      ];
      return t.t(keys[d.weekday - 1]);
    } catch (_) {
      return dateStr;
    }
  }

  /// The first wet day (rain chance above 60%) — used by the rain alert.
  Map<String, dynamic>? get _wetDay {
    for (final d in _forecast) {
      if (((d['rain'] ?? 0) as num) > 60) return d;
    }
    return null;
  }

  double get _weekLow {
    var v = 999.0;
    for (final d in _forecast) {
      final min = d['min'];
      if (min is num) v = math.min(v, min.toDouble());
    }
    return v == 999.0 ? 0 : v;
  }

  double get _weekHigh {
    var v = -999.0;
    for (final d in _forecast) {
      final max = d['max'];
      if (max is num) v = math.max(v, max.toDouble());
    }
    return v == -999.0 ? 0 : v;
  }

  String _savedLabel(AppStrings t) {
    final at = _savedAt;
    if (at == null) return '';
    final local = at.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '${t.t('updated_at')} $hh:$mm';
  }

  // ===========================================================
  // UI
  // ===========================================================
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
        title: Text(t.t('forecast_title')),
        actions: [
          IconButton(
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh, size: 20),
          ),
        ],
      ),
      body: _loading && _forecast.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _forecast.isEmpty
              ? _errorView(t)
              : _forecastView(t),
    );
  }

  Widget _errorView(AppStrings t) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber_outlined, size: 33, color: AppTheme.red),
            const SizedBox(height: AppSpacing.md),
            Text(
              t.t('forecast_error'),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _error ?? '',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12, color: AppTheme.textSecondary(context)),
            ),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              onPressed: _load,
              child: Text(t.t('common_retry')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _offlineBanner(AppStrings t) {
    return Container(
      width: double.infinity,
      color: AppTheme.amber.withValues(
          alpha: AppTheme.isDark(context) ? 0.24 : 0.16),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          const Icon(Icons.cloud_off, size: 16, color: AppTheme.amber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              t.t('no_internet'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ),
          if (_savedAt != null)
            Text(
              _savedLabel(t),
              style: TextStyle(
                fontSize: 11,
                color: AppTheme.textSecondary(context),
              ),
            ),
        ],
      ),
    );
  }

  Widget _forecastView(AppStrings t) {
    final weekLow = _weekLow;
    final weekHigh = _weekHigh;
    final wetDay = _wetDay;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        if (_offline) ...[
          _offlineBanner(t),
          const SizedBox(height: AppSpacing.md),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                t.t('forecast_range'),
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.textSecondary(context),
                ),
              ),
            ),
            _legendDot(AppTheme.red, t.t('high')),
            const SizedBox(width: 10),
            _legendDot(AppTheme.blue, t.t('low')),
          ],
        ),
        const SizedBox(height: 10),
        ...List.generate(_forecast.length, (i) {
          final day = _forecast[i];
          final code = (day['code'] ?? 0).round();
          final desc = WeatherService.describe(code);
          final rain = (day['rain'] ?? 0).round();
          final max = day['max'];
          final min = day['min'];
          final maxT = max is num ? max.round() : null;
          final minT = min is num ? min.round() : null;

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
            child: Column(
              children: [
                Row(
                  children: [
                    SizedBox(
                      width: 54,
                      child: Text(
                        i == 0
                            ? t.t('today')
                            : _dayName(t, (day['date'] as String?) ?? ''),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                    ),
                    Text(desc['emoji']!,
                        style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.t(WeatherService.codeKey(code)),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary(context),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        const Icon(Icons.water_drop,
                            size: 12, color: AppTheme.blue),
                        const SizedBox(width: 2),
                        Text(
                          '$rain%',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.blue,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 10),
                    Text(
                      maxT == null ? '--' : '$maxT°',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.red,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      minT == null ? '--' : '$minT°',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                  ],
                ),
                if (maxT != null && minT != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: SizedBox(
                            height: 8,
                            child: CustomPaint(
                              painter: _RangeBarPainter(
                                lo: minT.toDouble(),
                                hi: maxT.toDouble(),
                                min: weekLow,
                                max: weekHigh,
                                trackColor: AppTheme.surfaceAlt(context),
                                lowColor: AppTheme.blue,
                                highColor: AppTheme.red,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          );
        }),
        if (wetDay != null) ...[
          const SizedBox(height: 4),
          _rainAlertCard(t, wetDay),
        ] else if (_forecast.isNotEmpty) ...[
          const SizedBox(height: 4),
          _drySpellCard(t),
        ],
      ],
    );
  }

  Widget _legendDot(Color color, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: AppTheme.textSecondary(context),
          ),
        ),
      ],
    );
  }

  Widget _rainAlertCard(AppStrings t, Map<String, dynamic> wetDay) {
    final dayName = _dayName(t, wetDay['date'] as String? ?? '');
    final rain = (wetDay['rain'] ?? 0).round();

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppTheme.blue.withValues(
            alpha: AppTheme.isDark(context) ? 0.28 : 0.1),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.umbrella_outlined,
                size: 26,
                color: AppTheme.isDark(context)
                    ? AppColors.darkPrimary
                    : AppTheme.blue,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  t.t('rain_alert'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.isDark(context)
                        ? AppColors.darkPrimary
                        : AppTheme.blue,
                  ),
                ),
              ),
              Text(
                '$rain%',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.isDark(context)
                      ? const Color(0xFF90CAF9)
                      : AppTheme.blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            t.t('rain_alert_body').replaceAll('{day}', dayName),
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary(context),
              height: 1.4,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          ElevatedButton.icon(
            onPressed: () {
              context.push(
                '/reminders/add?type=irrigation&title=${Uri.encodeComponent(t.t('rain_reminder_title'))}',
              );
            },
            icon: const Icon(Icons.notifications_active_outlined, size: 18),
            label: Text(t.t('set_rain_reminder')),
          ),
        ],
      ),
    );
  }

  Widget _drySpellCard(AppStrings t) {
    return Container(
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
              const Icon(
                Icons.wb_sunny_outlined,
                size: 26,
                color: AppTheme.primary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                t.t('dry_spell'),
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.isDark(context)
                      ? AppColors.darkPrimary
                      : AppTheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            t.t('dry_spell_body'),
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textSecondary(context),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

/// Draws the low→high temperature range for one day inside the week's range.
class _RangeBarPainter extends CustomPainter {
  final double lo;
  final double hi;
  final double min;
  final double max;
  final Color trackColor;
  final Color lowColor;
  final Color highColor;

  const _RangeBarPainter({
    required this.lo,
    required this.hi,
    required this.min,
    required this.max,
    required this.trackColor,
    required this.lowColor,
    required this.highColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = trackColor,
    );

    final span = (max - min).abs() < 0.5 ? 1.0 : (max - min);
    final left = (((lo - min) / span).clamp(0.0, 1.0) * size.width).toDouble();
    final right = (((hi - min) / span).clamp(0.0, 1.0) * size.width).toDouble();
    final width = math.max(right - left, 6.0);

    final paint = Paint()
      ..shader = LinearGradient(
        colors: [lowColor, highColor],
      ).createShader(Rect.fromLTWH(0, 0, width, size.height));

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, 0, width, size.height),
        radius,
      ),
      paint,
    );
  }

  @override
  bool shouldRepaint(_RangeBarPainter oldDelegate) =>
      oldDelegate.lo != lo ||
      oldDelegate.hi != hi ||
      oldDelegate.min != min ||
      oldDelegate.max != max ||
      oldDelegate.trackColor != trackColor;
}
