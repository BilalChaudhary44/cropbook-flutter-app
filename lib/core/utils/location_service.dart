import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'user_store.dart';
import 'weather_store.dart';

/// Resolves where the farm is for weather, preferring the device's live GPS
/// location so the weather follows the phone instead of a hard-coded city.
///
/// Order: GPS → last saved location → the farmer's profile location → a
/// Sahiwal fallback. The resolved place is always persisted so the rest of the
/// app (dashboard, forecast, offline use) shares the same location.
class LocationService {
  static const double _fallbackLat = 30.6682;
  static const double _fallbackLon = 73.1114;
  static const String _fallbackCity = 'Sahiwal';

  /// Returns `{lat, lon, city}` for the current farm location.
  static Future<Map<String, dynamic>> resolve() async {
    final user = await UserStore.getCurrentUser();
    final profileCity = ((user?['location'] ?? '') as String).trim();

    // 1) Live GPS — what makes the weather follow the device.
    final gps = await _fromGps(profileCity);
    if (gps != null) {
      await WeatherStore.saveLocation(
        lat: gps['lat'] as double,
        lon: gps['lon'] as double,
        city: gps['city'] as String,
      );
      return gps;
    }

    // 2) Last known location (e.g. GPS worked earlier, offline now).
    final saved = await WeatherStore.loadLocation();
    if (saved != null) return saved;

    // 3) Geocode the farmer's profile location string.
    if (profileCity.isNotEmpty) {
      try {
        final places = await locationFromAddress(profileCity);
        if (places.isNotEmpty) {
          final place = places.first;
          final result = {
            'lat': place.latitude,
            'lon': place.longitude,
            'city': profileCity,
          };
          await WeatherStore.saveLocation(
            lat: place.latitude,
            lon: place.longitude,
            city: profileCity,
          );
          return result;
        }
      } catch (_) {
        // Geocoding is best-effort; fall through to the default.
      }
    }

    // 4) Last resort.
    return {
      'lat': _fallbackLat,
      'lon': _fallbackLon,
      'city': profileCity.isEmpty ? _fallbackCity : profileCity,
    };
  }

  /// Reads the device position, failing softly (null) when GPS is unsupported,
  /// denied or times out. [fallbackCity] labels the result when the reverse
  /// geocode cannot name the place.
  static Future<Map<String, dynamic>?> _fromGps(String fallbackCity) async {
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        return null;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 8),
        ),
      );

      String city = '';
      try {
        final places =
            await placemarkFromCoordinates(pos.latitude, pos.longitude);
        if (places.isNotEmpty) {
          final p = places.first;
          final parts = [p.locality, p.administrativeArea, p.country]
              .where((e) => e != null && e.trim().isNotEmpty)
              .cast<String>()
              .toList();
          city = parts.take(parts.length > 1 ? 2 : 1).join(', ');
        }
      } catch (_) {
        // Reverse geocoding may be unavailable on some platforms.
      }

      return {
        'lat': pos.latitude,
        'lon': pos.longitude,
        'city': city.isEmpty ? fallbackCity : city,
      };
    } catch (_) {
      return null;
    }
  }
}
