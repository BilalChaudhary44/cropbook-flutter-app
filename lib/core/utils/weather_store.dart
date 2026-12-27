import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Stores the farm's location for weather plus an offline copy of the last
/// weather data that was fetched successfully.
///
/// The cache is what lets the Weather screens still show numbers when the
/// phone has no internet connection (fields are often offline).
class WeatherStore {
  // ----- location -----
  static const _kLat = 'weather_lat';
  static const _kLon = 'weather_lon';
  static const _kCity = 'weather_city';

  // ----- offline cache -----
  static const _kCacheCurrent = 'weather_cache_current';
  static const _kCacheHourly = 'weather_cache_hourly';
  static const _kCacheAt = 'weather_cache_at';
  static const _kCacheLat = 'weather_cache_lat';
  static const _kCacheLon = 'weather_cache_lon';
  static const _kCacheForecast = 'weather_cache_forecast';
  static const _kCacheForecastAt = 'weather_cache_forecast_at';

  /// How long cached data counts as "fresh enough" to skip a network call.
  static const Duration cacheTtl = Duration(minutes: 10);

  // ===========================================================
  // LOCATION
  // ===========================================================
  static Future<void> saveLocation({
    required double lat,
    required double lon,
    required String city,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_kLat, lat);
    await prefs.setDouble(_kLon, lon);
    await prefs.setString(_kCity, city);
  }

  static Future<Map<String, dynamic>?> loadLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble(_kLat);
    final lon = prefs.getDouble(_kLon);
    final city = prefs.getString(_kCity);
    if (lat == null || lon == null) return null;
    return {'lat': lat, 'lon': lon, 'city': city ?? 'Farm'};
  }

  static Future<void> clearLocation() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kLat);
    await prefs.remove(_kLon);
    await prefs.remove(_kCity);
  }

  // ===========================================================
  // OFFLINE CACHE — current + hourly
  // ===========================================================
  static Future<void> saveWeather({
    required Map<String, dynamic> current,
    List<Map<String, dynamic>> hourly = const [],
    double? lat,
    double? lon,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCacheCurrent, jsonEncode(current));
    await prefs.setString(_kCacheHourly, jsonEncode(hourly));
    await prefs.setString(_kCacheAt, DateTime.now().toIso8601String());
    if (lat != null) await prefs.setDouble(_kCacheLat, lat);
    if (lon != null) await prefs.setDouble(_kCacheLon, lon);
  }

  /// Returns `{'current': Map, 'hourly': List<Map>, 'savedAt': DateTime,
  /// 'lat': double?, 'lon': double?}`, or null when nothing was ever cached.
  static Future<Map<String, dynamic>?> loadWeather() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCacheCurrent);
    if (raw == null) return null;

    final current = _decodeMap(raw);
    if (current == null) return null;

    return {
      'current': current,
      'hourly': _decodeMapList(prefs.getString(_kCacheHourly)),
      'savedAt': _decodeDate(prefs.getString(_kCacheAt)),
      'lat': prefs.getDouble(_kCacheLat),
      'lon': prefs.getDouble(_kCacheLon),
    };
  }

  // ===========================================================
  // OFFLINE CACHE — 7-day forecast
  // ===========================================================
  static Future<void> saveForecast(List<Map<String, dynamic>> days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCacheForecast, jsonEncode(days));
    await prefs.setString(_kCacheForecastAt, DateTime.now().toIso8601String());
  }

  /// Returns `{'days': List<Map>, 'savedAt': DateTime}`, or null.
  static Future<Map<String, dynamic>?> loadForecast() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kCacheForecast);
    if (raw == null) return null;
    return {
      'days': _decodeMapList(raw),
      'savedAt': _decodeDate(prefs.getString(_kCacheForecastAt)),
    };
  }

  // ===========================================================
  // HELPERS
  // ===========================================================
  /// Whether [savedAt] is recent enough that we can skip a network call.
  static bool isFresh(
    DateTime? savedAt, {
    Duration ttl = cacheTtl,
    DateTime? now,
  }) {
    if (savedAt == null) return false;
    final ref = now ?? DateTime.now();
    return ref.difference(savedAt).abs() <= ttl;
  }

  static Future<void> clearCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kCacheCurrent);
    await prefs.remove(_kCacheHourly);
    await prefs.remove(_kCacheAt);
    await prefs.remove(_kCacheLat);
    await prefs.remove(_kCacheLon);
    await prefs.remove(_kCacheForecast);
    await prefs.remove(_kCacheForecastAt);
  }

  static Map<String, dynamic>? _decodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return decoded.cast<String, dynamic>();
    } catch (_) {
      return null;
    }
    return null;
  }

  static List<Map<String, dynamic>> _decodeMapList(String? raw) {
    if (raw == null) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      }
    } catch (_) {
      return const [];
    }
    return const [];
  }

  static DateTime? _decodeDate(String? raw) =>
      raw == null ? null : DateTime.tryParse(raw);
}
