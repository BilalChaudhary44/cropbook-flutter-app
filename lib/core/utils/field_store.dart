import 'dart:convert';
import '../services/cloud_store.dart';
import 'user_store.dart';

/// Field model stored per user.
/// Key: "fields_<phone>" → JSON list of fields
class FieldStore {
  // ---------------------------------------------------------------
  // Load all fields for the current user
  // ---------------------------------------------------------------
  static Future<List<Map<String, dynamic>>> loadFields() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];

    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('fields_$phone');
    if (raw == null) return [];

    final list = jsonDecode(raw) as List<dynamic>;
    final fields = <Map<String, dynamic>>[];
    final seenIds = <String>{};
    for (final e in list) {
      final field = Map<String, dynamic>.from(e);
      final id = field['id']?.toString();
      // Guard against duplicated rows (e.g. demo data loaded more than once):
      // a repeated id would otherwise create several dropdown items with the
      // same value, which crashes DropdownButton.
      if (id != null && id.isNotEmpty) {
        if (!seenIds.add(id)) continue;
      }
      fields.add(field);
    }
    return fields;
  }

  // ---------------------------------------------------------------
  // Unique, non-empty field names, in first-seen order.
  //
  // Field dropdowns use the name as their value, and Flutter asserts that a
  // DropdownButton's value matches exactly one item. Two fields sharing a name
  // (e.g. demo data loaded twice, or the farmer adding the same name again)
  // would therefore crash the screen, so dropdowns build their items from this.
  // ---------------------------------------------------------------
  static List<String> uniqueFieldNames(List<Map<String, dynamic>> fields) {
    final seen = <String>{};
    final names = <String>[];
    for (final f in fields) {
      final name = (f['name'] ?? '').toString();
      if (name.isEmpty) continue;
      if (seen.add(name)) names.add(name);
    }
    return names;
  }

  // ---------------------------------------------------------------
  // Add a new field (called from Add Field screen)
  // ---------------------------------------------------------------
  static Future<void> addField({
    required String name,
    required double area,
    required String unit,
    required String soilType,
    required String waterSource,
    required String crop,
    required String status,
    required int daysGrown,
    required int daysTotal,
    String location = '',
    // Optional extras added in Phase 2 (Module 2). Defaults keep every
    // existing caller working unchanged.
    String variety = '',
    String season = '',
    String sowingDate = '',
    String expectedHarvest = '',
    String notes = '',
    String photoPath = '',
    double? latitude,
    double? longitude,
  }) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;

    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('fields_$phone');
    final List<Map<String, dynamic>> list = raw == null
        ? []
        : (jsonDecode(raw) as List)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

    list.add({
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'name': name,
      'area': area,
      'unit': unit,
      'soilType': soilType,
      'waterSource': waterSource,
      'crop': crop,
      'status': status,
      'daysGrown': daysGrown,
      'daysTotal': daysTotal,
      'location': location,
      'variety': variety,
      'season': season,
      'sowingDate': sowingDate,
      'expectedHarvest': expectedHarvest,
      'notes': notes,
      'photoPath': photoPath,
      'latitude': latitude,
      'longitude': longitude,
    });

    await prefs.setString('fields_$phone', jsonEncode(list));
  }

  // ---------------------------------------------------------------
  // Load a single field by id (null when it no longer exists)
  // ---------------------------------------------------------------
  static Future<Map<String, dynamic>?> getField(String id) async {
    final fields = await loadFields();
    for (final f in fields) {
      if ((f['id'] ?? '').toString() == id) return f;
    }
    return null;
  }

  // ---------------------------------------------------------------
  // Update an existing field, merging only the keys supplied.
  // ---------------------------------------------------------------
  static Future<void> updateField(
    String id,
    Map<String, dynamic> updates,
  ) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;

    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('fields_$phone');
    if (raw == null) return;

    final list = (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    for (final f in list) {
      if ((f['id'] ?? '').toString() == id) {
        f.addAll(updates);
        break;
      }
    }

    await prefs.setString('fields_$phone', jsonEncode(list));
  }

  // ---------------------------------------------------------------
  // Delete a field by id
  // ---------------------------------------------------------------
  static Future<void> deleteField(String id) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;

    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('fields_$phone');
    if (raw == null) return;

    final list = (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    list.removeWhere((f) => (f['id'] ?? '').toString() == id);

    await prefs.setString('fields_$phone', jsonEncode(list));
  }
}
