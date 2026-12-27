import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geocoding/geocoding.dart';

/// One piece of condition-based farm advice: a localization key, an icon and
/// the exact values (e.g. rain chance, wind, temperature) used to fill the
/// message in. Kept as data so the rules can be unit-tested and translated at
/// render time.
class WeatherAdvice {
  final String key;
  final String icon;
  final Map<String, String> params;

  const WeatherAdvice(this.key, this.icon, [this.params = const {}]);
}

/// Fetches live weather from Open-Meteo (free, no API key).
class WeatherService {
  static const _baseUrl = 'https://api.open-meteo.com/v1/forecast';
  static const _timeout = Duration(seconds: 12);

  // ===========================================================
  // CURRENT WEATHER (by lat/lon)
  // ===========================================================
  static Future<Map<String, dynamic>> current({
    required double lat,
    required double lon,
  }) async {
    final url = Uri.parse(
      '$_baseUrl'
          '?latitude=$lat'
          '&longitude=$lon'
          '&current=temperature_2m,relative_humidity_2m,wind_speed_10m,'
          'precipitation,weather_code'
          '&timezone=auto',
    );

    final response = await http.get(url).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Weather API error: ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final current = data['current'];
    if (current is! Map<String, dynamic>) {
      throw Exception('Weather API returned unexpected data');
    }
    return current;
  }

  // ===========================================================
  // CURRENT WEATHER (by city name)
  // Used for weather alerts on field locations.
  // ===========================================================
  static Future<Map<String, dynamic>?> currentByCity(String city) async {
    try {
      final locations = await locationFromAddress(city);
      if (locations.isEmpty) return null;

      final loc = locations.first;
      return await current(lat: loc.latitude, lon: loc.longitude);
    } catch (_) {
      return null;
    }
  }

  // ===========================================================
  // 7-DAY FORECAST
  // ===========================================================
  static Future<List<Map<String, dynamic>>> forecast({
    required double lat,
    required double lon,
  }) async {
    final url = Uri.parse(
      '$_baseUrl'
          '?latitude=$lat'
          '&longitude=$lon'
          '&daily=weather_code,temperature_2m_max,temperature_2m_min,'
          'precipitation_probability_max,wind_speed_10m_max'
          '&timezone=auto'
          '&forecast_days=7',
    );

    final response = await http.get(url).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Forecast API error: ${response.statusCode}');
    }
    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final daily = data['daily'];
    if (daily is! Map<String, dynamic>) {
      throw Exception('Forecast API returned unexpected data');
    }

    final dates = (daily['time'] as List?) ?? const [];
    final codes = (daily['weather_code'] as List?) ?? const [];
    final maxT = (daily['temperature_2m_max'] as List?) ?? const [];
    final minT = (daily['temperature_2m_min'] as List?) ?? const [];
    final rain = (daily['precipitation_probability_max'] as List?) ?? const [];
    final wind = (daily['wind_speed_10m_max'] as List?) ?? const [];

    return List.generate(dates.length, (i) {
      return {
        'date': dates[i],
        'code': i < codes.length ? codes[i] : 0,
        'max': i < maxT.length ? maxT[i] : null,
        'min': i < minT.length ? minT[i] : null,
        'rain': i < rain.length ? rain[i] : null,
        'wind': i < wind.length ? wind[i] : null,
      };
    });
  }

  // ===========================================================
  // HOURLY (next 2 days) — temperature, rain chance, wind, UV
  // Used by the Weather Today screen (hourly strip + UV index).
  // ===========================================================
  static Future<List<Map<String, dynamic>>> hourly({
    required double lat,
    required double lon,
    int days = 2,
  }) async {
    final url = Uri.parse(
      '$_baseUrl'
          '?latitude=$lat'
          '&longitude=$lon'
          '&hourly=temperature_2m,precipitation_probability,weather_code,'
          'wind_speed_10m,uv_index'
          '&timezone=auto'
          '&forecast_days=$days',
    );

    final response = await http.get(url).timeout(_timeout);
    if (response.statusCode != 200) {
      throw Exception('Hourly API error: ${response.statusCode}');
    }
    return parseHourly(response.body);
  }

  /// Turns an Open-Meteo `hourly` payload into simple maps with keys
  /// `time`, `temp`, `rain` (chance %), `code`, `wind` and `uv`.
  /// Kept separate from [hourly] so it can be tested without the network.
  static List<Map<String, dynamic>> parseHourly(String body) {
    final data = jsonDecode(body) as Map<String, dynamic>;
    final hourly = data['hourly'];
    if (hourly is! Map<String, dynamic>) {
      throw Exception('Hourly API returned unexpected data');
    }

    final times = _list(hourly['time']);
    final temps = _list(hourly['temperature_2m']);
    final rain = _list(hourly['precipitation_probability']);
    final codes = _list(hourly['weather_code']);
    final wind = _list(hourly['wind_speed_10m']);
    final uv = _list(hourly['uv_index']);

    return [
      for (var i = 0; i < times.length; i++)
        {
          'time': times[i],
          'temp': _numAt(temps, i),
          'rain': _numAt(rain, i),
          'code': _numAt(codes, i),
          'wind': _numAt(wind, i),
          'uv': _numAt(uv, i),
        },
    ];
  }

  /// Picks the hour in [hours] that matches the local hour of [now].
  /// Falls back to the first entry of the same day, then to nothing.
  static Map<String, dynamic>? hourAt(
    List<Map<String, dynamic>> hours,
    DateTime now,
  ) {
    Map<String, dynamic>? sameDay;
    for (final h in hours) {
      final t = DateTime.tryParse(h['time'] as String? ?? '');
      if (t == null) continue;
      if (t.year == now.year &&
          t.month == now.month &&
          t.day == now.day &&
          t.hour == now.hour) {
        return h;
      }
      if (sameDay == null &&
          t.year == now.year &&
          t.month == now.month &&
          t.day == now.day) {
        sameDay = h;
      }
    }
    return sameDay;
  }

  /// The highest chance of rain (%) among the remaining hours of [now]'s day.
  ///
  /// Hours that have already passed are ignored, so an evening screen does not
  /// keep showing a rain chance from the morning that can no longer happen.
  /// Returns null when no upcoming hour is available for the current day.
  static int? maxRainChanceToday(
    List<Map<String, dynamic>> hours,
    DateTime now,
  ) {
    final fromHour = DateTime(now.year, now.month, now.day, now.hour);
    int? best;
    for (final h in hours) {
      final t = DateTime.tryParse(h['time'] as String? ?? '');
      if (t == null) continue;
      if (t.year != now.year || t.month != now.month || t.day != now.day) {
        continue;
      }
      if (t.isBefore(fromHour)) continue;
      final rain = (h['rain'] as num?)?.round();
      if (rain != null && (best == null || rain > best)) best = rain;
    }
    return best;
  }

  /// WHO UV index band: `low`, `moderate`, `high`, `very_high` or `extreme`.
  static String uvCategory(num uv) {
    if (uv < 3) return 'low';
    if (uv < 6) return 'moderate';
    if (uv < 8) return 'high';
    if (uv < 11) return 'very_high';
    return 'extreme';
  }

  // ===========================================================
  // FARM ADVISORY — condition-based rules
  // ===========================================================
  /// Builds farm advice that reflects the actual weather. Everything the
  /// message needs (rain chance, wind, temperature, humidity, UV) is carried
  /// in [WeatherAdvice.params] so the text can be translated at render time.
  ///
  /// [rainChance] is the chance of rain (%), [rainMm] the precipitation in the
  /// last hour and [code] the WMO weather code. Items are returned in display
  /// order.
  static List<WeatherAdvice> advice({
    required int temp,
    required int humidity,
    required int wind,
    required double rainMm,
    required int? rainChance,
    required num? uv,
    required int code,
  }) {
    final out = <WeatherAdvice>[];
    final chanceText = rainChance == null ? '—' : '$rainChance%';
    final wetCode = (code >= 51 && code <= 67) ||
        (code >= 80 && code <= 82) ||
        code >= 95;
    final raining = rainMm > 0.5 || wetCode;

    // 1) Rain / irrigation — always shown, with the exact chance.
    if (raining || (rainChance ?? 0) >= 70) {
      out.add(WeatherAdvice('advice_rain_yes', '🌧️', {'chance': chanceText}));
    } else if ((rainChance ?? 0) >= 40) {
      out.add(WeatherAdvice('advice_rain_maybe', '🌦️', {'chance': chanceText}));
    } else {
      out.add(WeatherAdvice('advice_rain_no', '💧', {'chance': chanceText}));
    }

    // 2) Spraying — wind first, then rain, then heat.
    if (wind >= 20) {
      out.add(WeatherAdvice('advice_spray_wind', '💨', {'wind': '$wind'}));
    } else if (raining || (rainChance ?? 0) >= 60) {
      out.add(const WeatherAdvice('advice_spray_rain', '🌧️'));
    } else if (temp >= 35) {
      out.add(WeatherAdvice('advice_spray_heat', '🔥', {'temp': '$temp'}));
    } else {
      out.add(const WeatherAdvice('advice_spray_good', '✅'));
    }

    // 3) Heat or frost.
    if (temp >= 40) {
      out.add(WeatherAdvice('advice_heat', '🌡️', {'temp': '$temp'}));
    } else if (temp <= 5) {
      out.add(WeatherAdvice('advice_frost', '❄️', {'temp': '$temp'}));
    }

    // 4) Fungal disease risk — warm and very humid.
    if (humidity >= 85 && temp >= 20 && temp <= 35) {
      out.add(WeatherAdvice('advice_fungus', '🦠', {'humidity': '$humidity'}));
    }

    // 5) Strong sun.
    if (uv != null && uv >= 6) {
      out.add(WeatherAdvice('advice_uv', '🧴', {'uv': uv.round().toString()}));
    }

    return out;
  }

  /// Localization key for a WMO weather code (see [describe]).
  static String codeKey(int code) {
    if (code == 0) return 'w_clear';
    if (code == 1) return 'w_mainly_clear';
    if (code == 2) return 'w_partly_cloudy';
    if (code == 3) return 'w_overcast';
    if (code == 45 || code == 48) return 'w_fog';
    if (code >= 51 && code <= 57) return 'w_drizzle';
    if (code >= 61 && code <= 67) return 'w_rain';
    if (code >= 71 && code <= 77) return 'w_snow';
    if (code >= 80 && code <= 82) return 'w_showers';
    if (code >= 95) return 'w_thunder';
    return 'w_weather';
  }

  // ===========================================================
  // WEATHER CODE → EMOJI + DESCRIPTION
  // ===========================================================
  static Map<String, String> describe(int code) {
    if (code == 0) return {'emoji': '☀️', 'text': 'Clear sky'};
    if (code == 1) return {'emoji': '🌤️', 'text': 'Mainly clear'};
    if (code == 2) return {'emoji': '⛅', 'text': 'Partly cloudy'};
    if (code == 3) return {'emoji': '☁️', 'text': 'Overcast'};
    if (code == 45 || code == 48) return {'emoji': '🌫️', 'text': 'Foggy'};
    if (code >= 51 && code <= 57) return {'emoji': '🌦️', 'text': 'Drizzle'};
    if (code >= 61 && code <= 67) return {'emoji': '🌧️', 'text': 'Rain'};
    if (code >= 71 && code <= 77) return {'emoji': '❄️', 'text': 'Snow'};
    if (code >= 80 && code <= 82) return {'emoji': '🌧️', 'text': 'Rain showers'};
    if (code >= 95) return {'emoji': '⛈️', 'text': 'Thunderstorm'};
    return {'emoji': '🌡️', 'text': 'Weather'};
  }

  // ===========================================================
  // SMALL PARSING HELPERS
  // ===========================================================
  static List<dynamic> _list(dynamic value) =>
      value is List ? value : const [];

  static num _numAt(List<dynamic> list, int i) =>
      (i < list.length && list[i] is num) ? list[i] as num : 0;
}