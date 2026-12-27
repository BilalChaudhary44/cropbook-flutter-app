import 'dart:convert';
import '../services/cloud_store.dart';
import 'user_store.dart';

/// Records are stored per user, per field.
/// Keys: sowing_<phone>  |  fertilizer_<phone>  |  irrigation_<phone>
class RecordStore {
  // ===========================================================
  // SOWING
  // ===========================================================
  static Future<List<Map<String, dynamic>>> loadSowing() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('sowing_$phone');
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<void> addSowing({
    required String fieldId,
    required String fieldName,
    required String crop,
    required String variety,
    required String date,
    required String method,
    required double seedQty,
    required double rate,
    String treatment = '',
  }) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();

    final raw = prefs.getString('sowing_$phone');
    final list = raw == null
        ? <Map<String, dynamic>>[]
        : (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    list.add({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'fieldId': fieldId,
      'fieldName': fieldName,
      'crop': crop,
      'variety': variety,
      'date': date,
      'method': method,
      'seedQty': seedQty,
      'rate': rate,
      'treatment': treatment,
      'cost': seedQty * rate,
    });

    await prefs.setString('sowing_$phone', jsonEncode(list));
  }

  // ===========================================================
  // FERTILIZER
  // ===========================================================
  static Future<List<Map<String, dynamic>>> loadFertilizer() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('fertilizer_$phone');
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<void> addFertilizer({
    required String fieldId,
    required String fieldName,
    required String product,
    required String date,
    required int quantity,
    required double cost,
  }) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();

    final raw = prefs.getString('fertilizer_$phone');
    final list = raw == null
        ? <Map<String, dynamic>>[]
        : (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    list.add({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'fieldId': fieldId,
      'fieldName': fieldName,
      'product': product,
      'date': date,
      'quantity': quantity,
      'cost': cost,
    });

    await prefs.setString('fertilizer_$phone', jsonEncode(list));
  }

  // ===========================================================
  // IRRIGATION
  // ===========================================================
  static Future<List<Map<String, dynamic>>> loadIrrigation() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('irrigation_$phone');
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<void> addIrrigation({
    required String fieldId,
    required String fieldName,
    required String source,
    required String date,
    required String startTime,
    required double hours,
    required int number,
    required double cost,
    String remarks = '',
  }) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();

    final raw = prefs.getString('irrigation_$phone');
    final list = raw == null
        ? <Map<String, dynamic>>[]
        : (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    list.add({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'fieldId': fieldId,
      'fieldName': fieldName,
      'source': source,
      'date': date,
      'startTime': startTime,
      'hours': hours,
      'number': number,
      'cost': cost,
      'remarks': remarks,
    });

    await prefs.setString('irrigation_$phone', jsonEncode(list));
  }

  // ===========================================================
  // DELETE (by record id)
  // ===========================================================
  static Future<void> deleteSowing(String id) async =>
      _deleteById('sowing', id);

  static Future<void> deleteFertilizer(String id) async =>
      _deleteById('fertilizer', id);

  static Future<void> deleteIrrigation(String id) async =>
      _deleteById('irrigation', id);

  static Future<void> _deleteById(String kind, String id) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('${kind}_$phone');
    if (raw == null) return;

    final list = (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    list.removeWhere((e) => e['id'] == id);
    await prefs.setString('${kind}_$phone', jsonEncode(list));
  }
}