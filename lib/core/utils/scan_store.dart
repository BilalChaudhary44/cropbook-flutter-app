import 'dart:convert';

import '../services/cloud_store.dart';

import 'user_store.dart';

/// One saved leaf scan: the photo, the diagnosis and where the leaf was
/// collected. Stored per user as JSON so it survives restarts.
class ScanRecord {
  final String id;
  final String imagePath;
  final String diseaseKey;
  final double confidence;
  final String severity;
  final String fieldName;
  final String note;
  final DateTime date;

  /// Exact model class name (e.g. "tomato late blight"), or empty when the
  /// offline colour engine produced the result.
  final String label;

  const ScanRecord({
    required this.id,
    required this.imagePath,
    required this.diseaseKey,
    required this.confidence,
    required this.severity,
    this.fieldName = '',
    this.note = '',
    required this.date,
    this.label = '',
  });

  ScanRecord copyWith({
    String? fieldName,
    String? note,
  }) =>
      ScanRecord(
        id: id,
        imagePath: imagePath,
        diseaseKey: diseaseKey,
        confidence: confidence,
        severity: severity,
        fieldName: fieldName ?? this.fieldName,
        note: note ?? this.note,
        date: date,
        label: label,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'imagePath': imagePath,
        'diseaseKey': diseaseKey,
        'confidence': confidence,
        'severity': severity,
        'fieldName': fieldName,
        'note': note,
        'date': date.toIso8601String(),
        'label': label,
      };

  factory ScanRecord.fromJson(Map<String, dynamic> j) => ScanRecord(
        id: (j['id'] ?? '').toString(),
        imagePath: (j['imagePath'] ?? '').toString(),
        diseaseKey: (j['diseaseKey'] ?? 'unknown').toString(),
        confidence: ((j['confidence'] ?? 0) as num).toDouble(),
        severity: (j['severity'] ?? 'none').toString(),
        fieldName: (j['fieldName'] ?? '').toString(),
        note: (j['note'] ?? '').toString(),
        date: DateTime.tryParse((j['date'] ?? '').toString()) ?? DateTime.now(),
        label: (j['label'] ?? '').toString(),
      );
}

/// Stores the farmer's leaf scans on the phone, per user.
class ScanStore {
  static String _key(String phone) => 'leaf_scans_$phone';

  static int _seq = 0;

  static Future<List<ScanRecord>> load() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_key(phone));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => ScanRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> _save(List<ScanRecord> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _key(phone),
      jsonEncode(list.map((s) => s.toJson()).toList()),
    );
  }

  /// Saves a new scan and returns the stored copy (with its generated id).
  static Future<ScanRecord> add({
    required String imagePath,
    required String diseaseKey,
    required double confidence,
    required String severity,
    String fieldName = '',
    String note = '',
    String label = '',
    DateTime? date,
  }) async {
    final list = await load();
    final now = DateTime.now().microsecondsSinceEpoch;
    final seq = _seq++;
    final record = ScanRecord(
      id: '$now-$seq',
      imagePath: imagePath,
      diseaseKey: diseaseKey,
      confidence: confidence,
      severity: severity,
      fieldName: fieldName.trim(),
      note: note.trim(),
      date: date ?? DateTime.now(),
      label: label.trim(),
    );
    list.add(record);
    await _save(list);
    return record;
  }

  static Future<void> update(ScanRecord record) async {
    final list = await load();
    final index = list.indexWhere((s) => s.id == record.id);
    if (index == -1) return;
    list[index] = record;
    await _save(list);
  }

  static Future<void> delete(String id) async {
    final list = await load();
    list.removeWhere((s) => s.id == id);
    await _save(list);
  }

  static Future<ScanRecord?> getById(String id) async {
    final list = await load();
    for (final s in list) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Newest scan first.
  static Future<List<ScanRecord>> sorted() async {
    final list = await load();
    list.sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  /// Number of scans that were not healthy (useful for a badge/stat).
  static Future<int> diseasedCount() async {
    final list = await load();
    return list
        .where((s) =>
            s.diseaseKey != 'healthy' &&
            s.diseaseKey != 'unknown' &&
            s.diseaseKey != 'not_a_leaf')
        .length;
  }
}
