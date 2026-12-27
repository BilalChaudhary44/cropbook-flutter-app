import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/app_theme.dart';
import '../../core/localization/app_strings.dart';
import '../../core/widgets/app_bottom_nav.dart';
import '../../core/utils/location_service.dart';
import '../../core/utils/weather_store.dart';
import '../../core/utils/weather_service.dart';

class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  Map<String, dynamic>? _current;
  List<Map<String, dynamic>> _hourly = [];
  String _city = '';
  bool _loading = true;
  String? _error;

  /// True when the data on screen came from the offline cache instead of the
  /// network (either because we are offline, or because we skipped the fetch).
  bool _offline = false;
  DateTime? _savedAt;

  @override
  void initState() {
    super.initState();
    _init();
  }

  /// Offline-first: paint whatever we already have, then follow the device
  /// location and refresh when the place changed or the cache is stale.
  Future<void> _init() async {
    final cached = await WeatherStore.loadWeather();
    if (!mounted) return;

    if (cached != null) {
      setState(() {
        _current = cached['current'] as Map<String, dynamic>;
        _hourly = List<Map<String, dynamic>>.from(cached['hourly'] as List);
        _savedAt = cached['savedAt'] as DateTime?;
        _loading = false;
        _offline = false;
      });
    }

    final saved = await WeatherStore.loadLocation();
    if (saved != null && mounted) {
      final savedCity = (saved['city'] as String?) ?? '';
      if (savedCity.isNotEmpty) setState(() => _city = savedCity);
    }

    final loc = await _resolveLocation();
    if (!mounted) return;

    final cachedLat = cached?['lat'] as double?;
    final cachedLon = cached?['lon'] as double?;
    final lat = loc['lat'] as double;
    final lon = loc['lon'] as double;
    final moved = cachedLat == null ||
        cachedLon == null ||
        (cachedLat - lat).abs() > 0.01 ||
        (cachedLon - lon).abs() > 0.01;

    final city = (loc['city'] as String?) ?? '';
    if (city.isNotEmpty) setState(() => _city = city);

    if (!moved && WeatherStore.isFresh(cached?['savedAt'] as DateTime?)) return;

    await _refresh(loc: loc);
  }

  /// Fetches current + hourly weather for [loc] (resolving the location when
  /// none is given) and stores an offline copy of both.
  Future<void> _refresh({Map<String, dynamic>? loc}) async {
    if (_current == null) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final resolved = loc ?? await _resolveLocation();
      final lat = resolved['lat'] as double;
      final lon = resolved['lon'] as double;

      final current = await WeatherService.current(lat: lat, lon: lon);

      List<Map<String, dynamic>> hourly = const [];
      try {
        hourly = await WeatherService.hourly(lat: lat, lon: lon);
      } catch (_) {
        // The hourly strip is a nice-to-have; never fail the whole screen.
      }

      await WeatherStore.saveWeather(
        current: current,
        hourly: hourly,
        lat: lat,
        lon: lon,
      );

      if (!mounted) return;
      setState(() {
        _current = current;
        _hourly = hourly;
        final city = (resolved['city'] as String?) ?? '';
        if (city.isNotEmpty) _city = city;
        _savedAt = DateTime.now();
        _offline = false;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_current == null) {
          _error = e.toString();
        } else {
          // We already show cached numbers — just flag that they are offline.
          _offline = true;
        }
      });
    }
  }

  /// Resolves the farm's current location (GPS-first) so the weather follows
  /// the device instead of one fixed city.
  Future<Map<String, dynamic>> _resolveLocation() => LocationService.resolve();

  // ===========================================================
  // DERIVED VALUES
  // ===========================================================
  Map<String, dynamic>? get _thisHour {
    if (_hourly.isEmpty) return null;
    return WeatherService.hourAt(_hourly, DateTime.now());
  }

  /// The exact chance of rain today — the highest hourly probability among
  /// the remaining hours of the current day. Falls back to the current hour,
  /// then to null when no hourly data is available.
  int? get _rainChance {
    final best = WeatherService.maxRainChanceToday(_hourly, DateTime.now());
    if (best != null) return best;
    return (_thisHour?['rain'] as num?)?.round();
  }

  /// Condition-based farm advice for the current weather.
  List<WeatherAdvice> get _advisories {
    final current = _current ?? const <String, dynamic>{};
    return WeatherService.advice(
      temp: (current['temperature_2m'] ?? 0).round(),
      humidity: (current['relative_humidity_2m'] ?? 0).round(),
      wind: (current['wind_speed_10m'] ?? 0).round(),
      rainMm: ((current['precipitation'] ?? 0) as num).toDouble(),
      rainChance: _rainChance,
      uv: _thisHour?['uv'] as num?,
      code: (current['weather_code'] ?? 0).round(),
    );
  }

  /// Fills `{key}` placeholders in [text] with [params].
  String _fill(String text, Map<String, String> params) {
    var out = text;
    params.forEach((key, value) => out = out.replaceAll('{$key}', value));
    return out;
  }

  /// The next few hours for the horizontal strip (cached data may be older,
  /// in which case we simply show the hours we have).
  List<Map<String, dynamic>> get _strip {
    final now = DateTime.now();
    final upcoming = <Map<String, dynamic>>[];
    for (final h in _hourly) {
      final t = DateTime.tryParse(h['time'] as String? ?? '');
      if (t == null) continue;
      if (t.isBefore(now.subtract(const Duration(hours: 1)))) continue;
      upcoming.add(h);
      if (upcoming.length >= 12) break;
    }
    if (upcoming.isNotEmpty) return upcoming;
    return _hourly.take(12).toList();
  }

  String _hourLabel(String time) {
    final t = DateTime.tryParse(time);
    if (t == null) return '--:--';
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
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
        title: Text(t.t('weather_today')),
        actions: [
          IconButton(
            onPressed: _loading ? null : _refresh,
            icon: const Icon(Icons.refresh, size: 20),
          ),
          IconButton(
            onPressed: () => context.push('/weather/alerts'),
            icon: const Icon(Icons.notifications_none, size: 20),
          ),
          IconButton(
            onPressed: () => context.push('/weather/forecast'),
            icon: const Icon(Icons.calendar_today_outlined, size: 20),
          ),
        ],
      ),
      body: _loading && _current == null
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _current == null
              ? _errorView(t)
              : _weatherView(t),
      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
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
              t.t('weather_error'),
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
              style:
                  TextStyle(fontSize: 12, color: AppTheme.textSecondary(context)),
            ),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              onPressed: () => _refresh(),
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
      color: AppTheme.amber.withValues(alpha: AppTheme.isDark(context) ? 0.24 : 0.16),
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

  Widget _weatherView(AppStrings t) {
    final current = _current ?? const <String, dynamic>{};
    final temp = (current['temperature_2m'] ?? 0).round();
    final humidity = (current['relative_humidity_2m'] ?? 0).round();
    final wind = (current['wind_speed_10m'] ?? 0).round();
    final rainMm = (current['precipitation'] ?? 0);
    final code = (current['weather_code'] ?? 0).round();

    final thisHour = _thisHour;
    final rainChance = _rainChance;
    final uv = thisHour == null ? null : thisHour['uv'] as num?;

    return SingleChildScrollView(
      child: Column(
        children: [
          if (_offline) _offlineBanner(t),
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [AppTheme.blue, Color(0xFF0F4E78)],
              ),
            ),
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xl,
              AppSpacing.xxl,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    const Icon(Icons.location_on,
                        color: Colors.white, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      _city.isEmpty ? t.t('your_location') : _city,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                Icon(
                  _weatherIcon(code),
                  size: 72,
                  color: Colors.white,
                ),
                const SizedBox(height: 10),
                Text(
                  '$temp°C',
                  style: const TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  t.t(WeatherService.codeKey(code)),
                  style: const TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _infoCard(
                        icon: Icons.water_drop_outlined,
                        label: t.t('humidity'),
                        value: '$humidity%',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _infoCard(
                        icon: Icons.air_outlined,
                        label: t.t('wind'),
                        value: '$wind km/h',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _infoCard(
                        icon: Icons.umbrella_outlined,
                        label: t.t('rain_chance'),
                        value: rainChance == null
                            ? '$rainMm mm'
                            : '$rainChance%',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _infoCard(
                        icon: Icons.wb_sunny_outlined,
                        label: t.t('uv_index'),
                        value: uv == null
                            ? '—'
                            : '${uv.toStringAsFixed(0)} · '
                                '${t.t('uv_${WeatherService.uvCategory(uv)}')}',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),

                if (_strip.isNotEmpty) ...[
                  Text(
                    t.t('hourly'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                  const SizedBox(height: 10),
                   SizedBox(
                     height: 130,
                     child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _strip.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, i) {
                        final h = _strip[i];
                        final hCode = (h['code'] ?? 0).round();
                        final hTemp = (h['temp'] ?? 0).round();
                        final hRain = (h['rain'] ?? 0).round();
                        return Container(
                          width: 68,
                          padding: const EdgeInsets.symmetric(
                              vertical: 10, horizontal: 6),
                          decoration: BoxDecoration(
                            color: i == 0
                                ? AppTheme.primary.withValues(
                                    alpha:
                                        AppTheme.isDark(context) ? 0.32 : 0.12)
                                : Theme.of(context).cardColor,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            border: Border.all(
                              color: i == 0
                                  ? AppTheme.primary
                                  : AppTheme.cardBorder(context),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                               Text(
                                 i == 0
                                     ? t.t('now')
                                     : _hourLabel(h['time'] as String),
                                 maxLines: 1,
                                 overflow: TextOverflow.ellipsis,
                                 style: TextStyle(
                                   fontSize: 11,
                                   fontWeight: FontWeight.w600,
                                   color: AppTheme.textSecondary(context),
                                 ),
                               ),
                              const SizedBox(height: 6),
                              Icon(
                                _weatherIcon(hCode),
                                size: 22,
                                color: i == 0
                                    ? AppTheme.primary
                                    : AppTheme.textSecondary(context),
                              ),
                              const SizedBox(height: 6),
                               Text(
                                 '$hTemp°',
                                 maxLines: 1,
                                 overflow: TextOverflow.ellipsis,
                                 style: TextStyle(
                                   fontSize: 14,
                                   fontWeight: FontWeight.bold,
                                   color: AppTheme.textPrimary(context),
                                 ),
                               ),
                              const SizedBox(height: 2),
                               Text(
                                 '$hRain%',
                                 maxLines: 1,
                                 overflow: TextOverflow.ellipsis,
                                 style: const TextStyle(
                                   fontSize: 11,
                                   color: AppTheme.blue,
                                 ),
                               ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                ],

                Container(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  decoration: BoxDecoration(
                    color: AppTheme.softAccent(context, AppTheme.lightGreen),
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.t('farm_advisory'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final advice in _advisories) ...[
                        _adviceRow(
                          icon: advice.icon,
                          text: _fill(t.t(advice.key), advice.params),
                        ),
                        const SizedBox(height: 6),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.xl),

                OutlinedButton.icon(
                  onPressed: () => context.push('/weather/forecast'),
                  icon: const Icon(Icons.calendar_today_outlined,
                      color: AppTheme.primary),
                  label: Text(
                    t.t('view_forecast'),
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 52),
                    side: const BorderSide(color: AppTheme.primary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: AppTheme.cardDecoration(context, radius: AppRadius.lg),
      child: Column(
        children: [
          Icon(icon, size: 22, color: AppTheme.primary),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ],
      ),
    );
  }

  Widget _adviceRow({required String icon, required String text}) {
    return Row(
      children: [
        Icon(_adviceIcon(icon), size: 16, color: AppTheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12,
              color: AppTheme.textPrimary(context),
            ),
          ),
        ),
      ],
    );
  }

  IconData _weatherIcon(int code) {
    if (code == 0) return Icons.wb_sunny_outlined;
    if (code <= 3) return Icons.cloud_outlined;
    if (code <= 67) return Icons.water_drop_outlined;
    if (code <= 77) return Icons.ac_unit_outlined;
    if (code <= 99) return Icons.thunderstorm_outlined;
    return Icons.cloud_outlined;
  }

  IconData _adviceIcon(String icon) {
    switch (icon) {
      case '🌧️':
      case '🌦️':
        return Icons.umbrella_outlined;
      case '💧':
        return Icons.water_drop_outlined;
      case '💨':
        return Icons.air_outlined;
      case '🔥':
      case '🌡️':
        return Icons.thermostat_outlined;
      case '✅':
        return Icons.check_circle_outline;
      case '❄️':
        return Icons.ac_unit_outlined;
      case '🦠':
        return Icons.bug_report_outlined;
      case '🧴':
        return Icons.wb_sunny_outlined;
      default:
        return Icons.info_outline;
    }
  }
}
