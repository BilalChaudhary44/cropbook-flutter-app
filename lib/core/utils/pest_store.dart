import 'dart:convert';
import '../services/cloud_store.dart';
import 'user_store.dart';
import 'date_helpers.dart';

/// One pest (or disease) sighting in the field — the farmer's diary entry.
///
/// A spray cost entered here is counted exactly once by
/// `ExpenseStore.totalExpense()` through [PestStore.totalCost], so the farmer
/// never double-counts it against the manual Expenses screen.
class PestRecord {
  final String id;
  final String fieldName;
  final String cropName;
  final String pestName;
  final String severity;
  final String action;
  final String product;
  final String date;
  final double cost;
  final String note;

  const PestRecord({
    required this.id,
    this.fieldName = '',
    this.cropName = '',
    required this.pestName,
    required this.severity,
    required this.action,
    this.product = '',
    required this.date,
    this.cost = 0,
    this.note = '',
  });

  PestRecord copyWith({
    String? fieldName,
    String? cropName,
    String? pestName,
    String? severity,
    String? action,
    String? product,
    String? date,
    double? cost,
    String? note,
  }) {
    return PestRecord(
      id: id,
      fieldName: fieldName ?? this.fieldName,
      cropName: cropName ?? this.cropName,
      pestName: pestName ?? this.pestName,
      severity: severity ?? this.severity,
      action: action ?? this.action,
      product: product ?? this.product,
      date: date ?? this.date,
      cost: cost ?? this.cost,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fieldName': fieldName,
        'cropName': cropName,
        'pestName': pestName,
        'severity': severity,
        'action': action,
        'product': product,
        'date': date,
        'cost': cost,
        'note': note,
      };

  factory PestRecord.fromJson(Map<String, dynamic> j) => PestRecord(
        id: (j['id'] ?? '').toString(),
        fieldName: (j['fieldName'] ?? '').toString(),
        cropName: (j['cropName'] ?? '').toString(),
        pestName: (j['pestName'] ?? '').toString(),
        severity: (j['severity'] ?? 'Low').toString(),
        action: (j['action'] ?? 'Spray').toString(),
        product: (j['product'] ?? '').toString(),
        date: (j['date'] ?? '').toString(),
        cost: ((j['cost'] ?? 0) as num).toDouble(),
        note: (j['note'] ?? '').toString(),
      );
}

/// Stores the pest diary on the phone, per user.
class PestStore {
  static String _key(String phone) => 'pests_$phone';

  static int _seq = 0;

  /// Severity levels offered on the Add form.
  static const List<String> severities = ['Low', 'Medium', 'High'];

  /// Actions the farmer can take against a pest.
  static const List<String> actions = [
    'Spray',
    'Cultural',
    'Biological',
    'Monitoring',
    'Other',
  ];

  static Future<List<PestRecord>> load() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_key(phone));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => PestRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> _save(List<PestRecord> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _key(phone),
      jsonEncode(list.map((r) => r.toJson()).toList()),
    );
  }

  static Future<PestRecord> add({
    String fieldName = '',
    String cropName = '',
    required String pestName,
    required String severity,
    required String action,
    String product = '',
    required String date,
    double cost = 0,
    String note = '',
  }) async {
    final list = await load();
    final seq = _seq++;
    final id = '${DateTime.now().microsecondsSinceEpoch}-$seq';
    final record = PestRecord(
      id: id,
      fieldName: fieldName.trim(),
      cropName: cropName.trim(),
      pestName: pestName.trim(),
      severity: severity,
      action: action,
      product: product.trim(),
      date: date,
      cost: cost,
      note: note.trim(),
    );
    list.add(record);
    await _save(list);
    return record;
  }

  static Future<void> update(PestRecord record) async {
    final list = await load();
    final index = list.indexWhere((r) => r.id == record.id);
    if (index == -1) return;
    list[index] = record;
    await _save(list);
  }

  static Future<void> delete(String id) async {
    final list = await load();
    list.removeWhere((r) => r.id == id);
    await _save(list);
  }

  /// Newest first, for the list screen.
  static Future<List<PestRecord>> sorted() async {
    final list = await load();
    list.sort((a, b) {
      final da = DateHelpers.parse(a.date);
      final db = DateHelpers.parse(b.date);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
    return list;
  }

  /// Spray/treatment money spent, counted once by the money model.
  static Future<double> totalCost() async {
    final list = await load();
    double total = 0;
    for (final r in list) {
      total += r.cost;
    }
    return total;
  }

  /// How many sightings are still at high severity (top summary chip).
  static Future<int> highCount() async {
    final list = await load();
    return list.where((r) => r.severity == 'High').length;
  }

  /// The most common pest name, for the summary chip.
  static Future<String> topPest() async {
    final list = await load();
    final counts = <String, int>{};
    for (final r in list) {
      if (r.pestName.isEmpty) continue;
      counts[r.pestName] = (counts[r.pestName] ?? 0) + 1;
    }
    String best = '';
    int bestCount = 0;
    counts.forEach((name, count) {
      if (count > bestCount) {
        best = name;
        bestCount = count;
      }
    });
    return best;
  }
}
