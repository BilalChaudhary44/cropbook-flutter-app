import 'dart:convert' show base64Url, utf8;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:shared_preferences/shared_preferences.dart';

import 'user_profile_service.dart';

class CloudStore {
  CloudStore._(this._uid, this._data, this._prefs);

  final String? _uid;
  final Map<String, dynamic> _data;
  final SharedPreferences? _prefs;

  static CloudStore? _instance;

  static const List<String> _migratedPrefixes = [
    'fields_',
    'sowing_',
    'fertilizer_',
    'irrigation_',
    'expenses_',
    'budget_',
    'category_budgets_',
    'harvests_',
    'sales_',
    'labour_',
    'credits_',
    'machines_',
    'fuel_',
    'pests_',
    'leases_',
    'water_turns_',
    'seasons_',
    'current_season_',
    'reminders_',
    'leaf_scans_',
    'stock_',
    'stock_moves_',
    'market_rates_manual_',
  ];

  static const List<String> _ownedLocalPrefixes = [
    ..._migratedPrefixes,
    'user_',
    'firebase_local_phone_',
    'profile_image_',
    'settings_',
    'weather_',
  ];

  static const Set<String> _ownedLocalKeys = {
    'logged_in_phone',
  };

  static bool isOwnedKey(String key) =>
      _ownedLocalKeys.contains(key) ||
      _ownedLocalPrefixes.any(key.startsWith);

  static Future<CloudStore> getInstance() async {
    final uid = Firebase.apps.isNotEmpty
        ? FirebaseAuth.instance.currentUser?.uid
        : null;
    if (uid == null) {
      final prefs = await SharedPreferences.getInstance();
      final data = <String, dynamic>{
        for (final key in prefs.getKeys()) key: prefs.get(key),
      };
      return CloudStore._(null, data, prefs);
    }

    final cached = _instance;
    if (cached != null && cached._uid == uid) return cached;

    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('data')
        .get();
    final data = <String, dynamic>{
      for (final doc in snapshot.docs)
        (doc.data()['key'] as String?) ?? _decodeKey(doc.id):
            doc.data()['value'],
    };
    final instance = CloudStore._(uid, data, null);
    _instance = instance;
    return instance;
  }

  static void reset() => _instance = null;

  static String _encodeKey(String key) => base64Url.encode(utf8.encode(key));

  static String _decodeKey(String encoded) {
    try {
      return utf8.decode(base64Url.decode(encoded));
    } catch (_) {
      return encoded;
    }
  }

  CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseFirestore.instance.collection('users').doc(_uid).collection('data');

  DocumentReference<Map<String, dynamic>> _doc(String key) =>
      _collection.doc(_encodeKey(key));

  Future<void> _write(String key, Object? value) async {
    _data[key] = value;
    final local = _prefs;
    if (local != null) {
      await _writeLocal(local, key, value);
      return;
    }
    await _doc(key).set({'key': key, 'value': value});
  }

  static Future<void> _writeLocal(
    SharedPreferences prefs,
    String key,
    Object? value,
  ) async {
    if (value is String) {
      await prefs.setString(key, value);
    } else if (value is bool) {
      await prefs.setBool(key, value);
    } else if (value is int) {
      await prefs.setInt(key, value);
    } else if (value is num) {
      await prefs.setDouble(key, value.toDouble());
    } else if (value is List<String>) {
      await prefs.setStringList(key, value);
    }
  }

  String? getString(String key) {
    final value = _data[key];
    return value is String ? value : null;
  }

  Future<bool> setString(String key, String value) async {
    await _write(key, value);
    return true;
  }

  List<String>? getStringList(String key) {
    final value = _data[key];
    if (value is List) return value.map((e) => e.toString()).toList();
    return null;
  }

  Future<bool> setStringList(String key, List<String> value) async {
    await _write(key, value);
    return true;
  }

  bool? getBool(String key) {
    final value = _data[key];
    return value is bool ? value : null;
  }

  Future<bool> setBool(String key, bool value) async {
    await _write(key, value);
    return true;
  }

  int? getInt(String key) {
    final value = _data[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    return null;
  }

  Future<bool> setInt(String key, int value) async {
    await _write(key, value);
    return true;
  }

  double? getDouble(String key) {
    final value = _data[key];
    if (value is num) return value.toDouble();
    return null;
  }

  Future<bool> setDouble(String key, double value) async {
    await _write(key, value);
    return true;
  }

  Object? get(String key) => _data[key];

  bool containsKey(String key) => _data.containsKey(key);

  Future<bool> remove(String key) async {
    _data.remove(key);
    final local = _prefs;
    if (local != null) return local.remove(key);
    await _doc(key).delete();
    return true;
  }

  Set<String> getKeys() => _data.keys.toSet();

  Future<void> clear() async {
    final local = _prefs;
    if (local != null) {
      final keys = local.getKeys().where(isOwnedKey).toList();
      for (final key in keys) {
        await local.remove(key);
      }
      _data.removeWhere((key, _) => isOwnedKey(key));
      return;
    }
    final snapshot = await _collection.get();
    for (final doc in snapshot.docs) {
      await doc.reference.delete();
    }
    _data.clear();
  }

  Future<Map<String, dynamic>> exportAll() async {
    final local = _prefs;
    final entries = _data.entries.where((e) {
      if (local == null) return true;
      return isOwnedKey(e.key);
    });
    return Map<String, dynamic>.fromEntries(entries);
  }

  Future<void> importAll(
    Map<String, dynamic> data, {
    bool clearExisting = false,
  }) async {
    if (clearExisting) {
      await clear();
    }
    final local = _prefs;
    for (final entry in data.entries) {
      if (entry.value == null) continue;
      if (local != null && !isOwnedKey(entry.key)) continue;
      await _write(entry.key, entry.value);
    }
  }

  static bool _isMigratedKey(String key) =>
      _migratedPrefixes.any(key.startsWith);

  static Future<void> migrateFromSharedPreferences(String uid) async {
    if (Firebase.apps.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final cloud = CloudStore._(uid, <String, dynamic>{}, null);

    for (final key in prefs.getKeys().toList()) {
      if (!_isMigratedKey(key)) continue;
      final value = prefs.get(key);
      if (value != null) await cloud._write(key, value);
    }

    await _migrateProfilePhotos(prefs, uid);

    for (final key in prefs.getKeys().toList()) {
      if (_isMigratedKey(key) ||
          key.startsWith('user_') ||
          key.startsWith('firebase_local_phone_') ||
          key.startsWith('profile_image_') ||
          key == 'logged_in_phone') {
        await prefs.remove(key);
      }
    }
    reset();
  }

  static Future<void> _migrateProfilePhotos(
    SharedPreferences prefs,
    String uid,
  ) async {
    for (final key in prefs.getKeys().toList()) {
      if (!key.startsWith('profile_image_')) continue;
      final path = prefs.getString(key);
      if (path == null || path.isEmpty) continue;
      final profile = await UserProfileService.read(uid) ?? <String, dynamic>{};
      profile['photoUrl'] = path;
      await UserProfileService.update(uid, profile);
    }
  }
}
