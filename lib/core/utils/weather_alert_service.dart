import 'package:flutter/widgets.dart';
import 'field_store.dart';
import 'settings_store.dart';
import 'weather_service.dart';
import 'notification_service.dart';
import 'user_store.dart';
import '../localization/app_strings.dart';

/// One farm-weather alert, kept as data so it can be translated at render
/// time instead of being baked into a hardcoded English sentence.
class WeatherAlert {
  /// Matches a key in `AppStrings` (`alert_heavy_rain`, `alert_wind`, ...).
  final String type;

  /// The field the alert is about (already resolved from the field store).
  final String field;

  /// Temperature in °C — only used by the heat alert.
  final num temp;

  final String icon;

  const WeatherAlert({
    required this.type,
    required this.field,
    required this.temp,
    required this.icon,
  });

  /// Renders this alert for [t], filling in `{field}` and `{temp}`.
  String message(AppStrings t) {
    final key = 'alert_$type';
    var text = t.t(key);
    if (text == key) text = t.t('alert_generic');
    return '$icon ${text.replaceAll('{field}', field).replaceAll('{temp}', temp.toStringAsFixed(0))}';
  }

  @override
  String toString() => 'WeatherAlert($type, $field)';
}

/// Checks weather at each field's location and builds alerts.
class WeatherAlertService {
  /// The last time we ran a check (in-memory).
  /// Prevents spamming alerts during the same app session.
  static final Set<String> _shownAlerts = {};

  /// Runs a weather check for all fields and returns the alerts found.
  static Future<List<WeatherAlert>> checkAllFields() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];

    final fields = await FieldStore.loadFields();
    if (fields.isEmpty) return [];

    final alerts = <WeatherAlert>[];

    for (final field in fields) {
      final fieldName = (field['name'] ?? 'Field').toString();
      final fieldLocation = (field['location'] ?? '').toString();
      final lat = (field['latitude'] as num?)?.toDouble();
      final lon = (field['longitude'] as num?)?.toDouble();
      final hasCoords = lat != null && lon != null;

      // Need either exact coordinates or a place name to find the weather.
      if (!hasCoords && fieldLocation.isEmpty) continue;

      try {
        // Prefer the field's own coordinates (reliable); only fall back to
        // geocoding a place name, which often fails for village names.
        final weather = hasCoords
            ? await WeatherService.current(lat: lat, lon: lon)
            : await WeatherService.currentByCity(fieldLocation);
        if (weather == null) continue;

        final temp = (weather['temperature_2m'] ?? 0) as num;
        final wind = (weather['wind_speed_10m'] ?? 0) as num;
        final rain = (weather['precipitation'] ?? 0) as num;
        final humidity = (weather['relative_humidity_2m'] ?? 0) as num;
        final code = (weather['weather_code'] ?? 0) as num;

        void add(String type, String icon) =>
            alerts.add(WeatherAlert(
                type: type, field: fieldName, temp: temp, icon: icon));

        // ===== Apply rules =====

        // Heavy rain
        if (rain > 5 || (code >= 61 && code <= 67)) {
          add('heavy_rain', '🌧️');
        } else if (rain > 0.5) {
          add('light_rain', '🌦️');
        }

        // Strong wind
        if (wind > 30) add('wind', '💨');

        // Extreme heat
        if (temp > 40) add('heat', '🔥');

        // Frost risk
        if (temp < 5) add('frost', '❄️');

        // High humidity + heat = fungal disease risk
        if (humidity > 85 && temp > 25 && temp < 35) add('humidity', '🦠');
      } catch (_) {
        // skip this field silently
      }
    }

    return alerts;
  }

  /// Runs the check and shows a notification for each new alert, using the
  /// language the app is currently set to.
  static Future<void> runAndNotify() async {
    final alerts = await checkAllFields();
    if (alerts.isEmpty) return;

    final language = await SettingsStore.language();
    final t = AppStrings(Locale(language));

    int id = 1000;
    for (final alert in alerts) {
      final msg = alert.message(t);

      // Show each unique alert only once per app session
      if (_shownAlerts.contains(msg)) continue;
      _shownAlerts.add(msg);

      await NotificationService.show(
        id: id++,
        title: t.t('weather_alert_notif'),
        body: msg,
      );
    }
  }
}
