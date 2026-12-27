import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/localization/app_strings.dart';
import 'package:cropbook/core/utils/weather_service.dart';
import 'package:cropbook/core/utils/weather_store.dart';

/// A small but realistic Open-Meteo `hourly` payload.
const _hourlyBody = '''
{
  "hourly": {
    "time": ["2026-10-15T00:00", "2026-10-15T01:00", "2026-10-15T02:00"],
    "temperature_2m": [22.5, 21.0, 20.5],
    "precipitation_probability": [10, 20, 55],
    "weather_code": [0, 2, 61],
    "wind_speed_10m": [5.0, 6.5, 9.0],
    "uv_index": [0.0, 0.5, 1.2]
  }
}
''';

void main() {
  group('WeatherService.parseHourly', () {
    test('maps every Open-Meteo array into simple hourly maps', () {
      final hours = WeatherService.parseHourly(_hourlyBody);

      expect(hours, hasLength(3));
      expect(hours.first['time'], '2026-10-15T00:00');
      expect(hours.first['temp'], 22.5);
      expect(hours[1]['rain'], 20);
      expect(hours[2]['code'], 61);
      expect(hours[2]['wind'], 9.0);
      expect(hours[2]['uv'], 1.2);
    });

    test('fills missing values with zero instead of throwing', () {
      final hours = WeatherService.parseHourly(
        '{"hourly":{"time":["2026-10-15T00:00"]}}',
      );
      expect(hours, hasLength(1));
      expect(hours.first['temp'], 0);
      expect(hours.first['uv'], 0);
    });
  });

  group('WeatherService.hourAt', () {
    final hours = WeatherService.parseHourly(_hourlyBody);

    test('returns the entry for the same local hour', () {
      final picked = WeatherService.hourAt(hours, DateTime(2026, 10, 15, 1, 45));
      expect(picked?['temp'], 21.0);
    });

    test('falls back to the first entry of the same day', () {
      final picked = WeatherService.hourAt(hours, DateTime(2026, 10, 15, 9));
      expect(picked?['time'], '2026-10-15T00:00');
    });

    test('returns null when no hour shares the day', () {
      final picked = WeatherService.hourAt(hours, DateTime(2026, 10, 16, 1));
      expect(picked, isNull);
    });
  });

  group('WeatherService.maxRainChanceToday', () {
    final hours = WeatherService.parseHourly(_hourlyBody);

    test('considers every upcoming hour of the day', () {
      final chance = WeatherService.maxRainChanceToday(
        hours,
        DateTime(2026, 10, 15, 0, 30),
      );
      expect(chance, 55);
    });

    test('ignores hours that have already passed', () {
      // The 55% belongs to 02:00, which is still ahead at 01:15.
      expect(
        WeatherService.maxRainChanceToday(hours, DateTime(2026, 10, 15, 1, 15)),
        55,
      );
      // After 02:00 no upcoming hour is left for the day.
      expect(
        WeatherService.maxRainChanceToday(hours, DateTime(2026, 10, 15, 3)),
        isNull,
      );
    });

    test('returns null when no hour falls on the given day', () {
      expect(
        WeatherService.maxRainChanceToday(hours, DateTime(2026, 10, 16, 1)),
        isNull,
      );
    });
  });

  group('WeatherService.uvCategory', () {
    test('uses the WHO UV bands', () {
      expect(WeatherService.uvCategory(1), 'low');
      expect(WeatherService.uvCategory(4), 'moderate');
      expect(WeatherService.uvCategory(7), 'high');
      expect(WeatherService.uvCategory(9), 'very_high');
      expect(WeatherService.uvCategory(12), 'extreme');
    });
  });

  group('WeatherService.codeKey', () {
    test('maps WMO weather codes to localization keys', () {
      expect(WeatherService.codeKey(0), 'w_clear');
      expect(WeatherService.codeKey(3), 'w_overcast');
      expect(WeatherService.codeKey(45), 'w_fog');
      expect(WeatherService.codeKey(63), 'w_rain');
      expect(WeatherService.codeKey(80), 'w_showers');
      expect(WeatherService.codeKey(95), 'w_thunder');
      expect(WeatherService.codeKey(999), 'w_thunder');
    });
  });

  group('WeatherService.advice', () {
    List<String> keys(List<WeatherAdvice> a) => a.map((x) => x.key).toList();

    test('flags rain and tells the farmer to skip irrigation', () {
      final advice = WeatherService.advice(
        temp: 28,
        humidity: 60,
        wind: 8,
        rainMm: 3,
        rainChance: 85,
        uv: 4,
        code: 61,
      );
      expect(keys(advice), contains('advice_rain_yes'));
      // The exact rain chance is carried through to fill the message.
      final rain = advice.firstWhere((a) => a.key == 'advice_rain_yes');
      expect(rain.params['chance'], '85%');
    });

    test('says no rain when the chance is low and it is dry', () {
      final advice = WeatherService.advice(
        temp: 28,
        humidity: 60,
        wind: 8,
        rainMm: 0,
        rainChance: 5,
        uv: 4,
        code: 0,
      );
      expect(keys(advice), contains('advice_rain_no'));
      expect(keys(advice), contains('advice_spray_good'));
    });

    test('blocks spraying when it is too windy', () {
      final advice = WeatherService.advice(
        temp: 28,
        humidity: 60,
        wind: 32,
        rainMm: 0,
        rainChance: 10,
        uv: 4,
        code: 0,
      );
      final wind = advice.firstWhere((a) => a.key == 'advice_spray_wind');
      expect(wind.params['wind'], '32');
      expect(keys(advice), isNot(contains('advice_spray_good')));
    });

    test('blocks spraying in the rain even when calm', () {
      final advice = WeatherService.advice(
        temp: 28,
        humidity: 90,
        wind: 5,
        rainMm: 2,
        rainChance: 80,
        uv: 2,
        code: 63,
      );
      expect(
        keys(advice),
        anyOf(contains('advice_spray_rain'), contains('advice_spray_wind')),
      );
      expect(keys(advice), isNot(contains('advice_spray_good')));
    });

    test('warns about heat and strong sun on a hot day', () {
      final advice = WeatherService.advice(
        temp: 41,
        humidity: 40,
        wind: 10,
        rainMm: 0,
        rainChance: 20,
        uv: 9,
        code: 0,
      );
      expect(keys(advice), contains('advice_heat'));
      expect(keys(advice), contains('advice_uv'));
      expect(keys(advice), isNot(contains('advice_fungus')));
    });

    test('warns about fungus when it is warm and very humid', () {
      final advice = WeatherService.advice(
        temp: 30,
        humidity: 92,
        wind: 8,
        rainMm: 0,
        rainChance: 20,
        uv: 5,
        code: 2,
      );
      final fungus = advice.firstWhere((a) => a.key == 'advice_fungus');
      expect(fungus.params['humidity'], '92');
      expect(keys(advice), contains('advice_spray_good'));
    });

    test('warns about frost on a cold morning', () {
      final advice = WeatherService.advice(
        temp: 2,
        humidity: 70,
        wind: 6,
        rainMm: 0,
        rainChance: 0,
        uv: 0,
        code: 0,
      );
      final frost = advice.firstWhere((a) => a.key == 'advice_frost');
      expect(frost.params['temp'], '2');
    });
  });

  group('WeatherStore offline cache', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('saves and reloads the current + hourly weather', () async {
      await WeatherStore.saveWeather(
        current: {'temperature_2m': 22, 'weather_code': 1},
        hourly: [
          {'time': '2026-10-15T00:00', 'temp': 20},
          {'time': '2026-10-15T01:00', 'temp': 21},
        ],
      );

      final cached = await WeatherStore.loadWeather();
      expect(cached, isNotNull);
      expect((cached!['current'] as Map)['temperature_2m'], 22);
      expect((cached['hourly'] as List), hasLength(2));
      expect(cached['savedAt'], isA<DateTime>());
    });

    test('returns null before anything is cached', () async {
      expect(await WeatherStore.loadWeather(), isNull);
      expect(await WeatherStore.loadForecast(), isNull);
    });

    test('remembers which location the cached weather belongs to', () async {
      await WeatherStore.saveWeather(
        current: {'temperature_2m': 22},
        lat: 31.50,
        lon: 74.35,
      );

      final cached = await WeatherStore.loadWeather();
      expect(cached!['lat'], 31.50);
      expect(cached['lon'], 74.35);

      await WeatherStore.clearCache();
      expect(await WeatherStore.loadWeather(), isNull);
    });

    test('saves and reloads the 7-day forecast', () async {
      await WeatherStore.saveForecast([
        {'date': '2026-10-15', 'code': 0, 'max': 30, 'min': 18},
      ]);

      final cached = await WeatherStore.loadForecast();
      expect(cached, isNotNull);
      expect((cached!['days'] as List), hasLength(1));
    });

    test('isFresh respects the TTL window', () {
      final saved = DateTime(2026, 10, 15, 8);
      expect(WeatherStore.isFresh(saved, now: saved), isTrue);
      expect(
        WeatherStore.isFresh(
          saved,
          now: saved.add(const Duration(minutes: 9)),
        ),
        isTrue,
      );
      expect(
        WeatherStore.isFresh(
          saved,
          now: saved.add(const Duration(minutes: 11)),
        ),
        isFalse,
      );
      expect(WeatherStore.isFresh(null), isFalse);
    });

    test('clearCache removes every cached value', () async {
      await WeatherStore.saveWeather(current: {'temperature_2m': 22});
      await WeatherStore.saveForecast([
        {'date': '2026-10-15'},
      ]);

      await WeatherStore.clearCache();

      expect(await WeatherStore.loadWeather(), isNull);
      expect(await WeatherStore.loadForecast(), isNull);
    });

    test('round-trips the farm location', () async {
      await WeatherStore.saveLocation(lat: 30.66, lon: 73.11, city: 'Sahiwal');

      final loc = await WeatherStore.loadLocation();
      expect(loc, isNotNull);
      expect(loc!['lat'], 30.66);
      expect(loc['city'], 'Sahiwal');

      await WeatherStore.clearLocation();
      expect(await WeatherStore.loadLocation(), isNull);
    });
  });

  group('Weather localization keys', () {
    const keys = [
      'weather_today',
      'humidity',
      'wind',
      'rain_chance',
      'uv_index',
      'uv_low',
      'uv_moderate',
      'uv_high',
      'uv_very_high',
      'uv_extreme',
      'hourly',
      'now',
      'updated_at',
      'weather_error',
      'view_forecast',
      'farm_advisory',
      'advice_rain_yes',
      'advice_rain_maybe',
      'advice_rain_no',
      'advice_spray_good',
      'advice_spray_wind',
      'advice_spray_rain',
      'advice_spray_heat',
      'advice_heat',
      'advice_frost',
      'advice_fungus',
      'advice_uv',
      'w_clear',
      'w_thunder',
      'w_weather',
      'forecast_title',
      'forecast_range',
      'forecast_error',
      'high',
      'low',
      'today',
      'day_mon',
      'day_sun',
      'rain_alert',
      'rain_alert_body',
      'dry_spell',
      'dry_spell_body',
      'alerts_error',
      'no_alerts',
      'no_alerts_hint',
      'weather_alert_notif',
      'alert_generic',
      'alert_heavy_rain',
      'alert_light_rain',
      'alert_wind',
      'alert_heat',
      'alert_frost',
      'alert_humidity',
      'no_internet',
    ];

    test('every weather key resolves in English and Urdu', () {
      const en = AppStrings.english;
      const ur = AppStrings(Locale('ur'));

      for (final key in keys) {
        expect(en.t(key), isNot(key), reason: 'missing English value: $key');
        expect(ur.t(key), isNot(key), reason: 'missing Urdu value: $key');
      }
    });

    test('alert messages fill in the field and temperature', () {
      const en = AppStrings.english;
      const ur = AppStrings(Locale('ur'));

      expect(en.t('rain_alert_body'), contains('{day}'));
      expect(ur.t('rain_alert_body'), contains('{day}'));
      expect(en.t('alert_heat'), contains('{field}'));
      expect(en.t('alert_heat'), contains('{temp}'));
    });

    test('advice messages carry their exact values', () {
      const en = AppStrings.english;
      const ur = AppStrings(Locale('ur'));

      expect(en.t('advice_rain_no'), contains('{chance}'));
      expect(ur.t('advice_rain_no'), contains('{chance}'));
      expect(en.t('advice_spray_wind'), contains('{wind}'));
      expect(en.t('advice_heat'), contains('{temp}'));
      expect(en.t('advice_fungus'), contains('{humidity}'));
      expect(en.t('advice_uv'), contains('{uv}'));
    });
  });

  group('Weather JSON shape is cache-safe', () {
    test('hourly maps survive a JSON round-trip', () {
      final hours = WeatherService.parseHourly(_hourlyBody);
      final decoded = (jsonDecode(jsonEncode(hours)) as List)
          .map((e) => (e as Map).cast<String, dynamic>())
          .toList();

      expect(decoded, hasLength(hours.length));
      expect(decoded.first['time'], hours.first['time']);
      expect(decoded.last['code'], hours.last['code']);
    });
  });
}
