import 'dart:convert';
import '../services/cloud_store.dart';
import 'user_store.dart';
import 'date_helpers.dart';

/// One piece of hired farm work: who did it, what they did, for how long and
/// at what daily wage.
///
/// The cost of a record is always `days × rate`, so the farmer only enters the
/// two numbers he actually knows. A record is either paid or still owed
/// ([paid]); the outstanding amount is shown on the Labour screen.
class LabourRecord {
  final String id;
  final String worker;
  final String workType;
  final String fieldName;
  final String date;
  final double days;
  final double rate;
  final bool paid;
  final String note;

  const LabourRecord({
    required this.id,
    required this.worker,
    required this.workType,
    required this.fieldName,
    required this.date,
    required this.days,
    required this.rate,
    this.paid = false,
    this.note = '',
  });

  double get amount => days * rate;

  LabourRecord copyWith({
    String? worker,
    String? workType,
    String? fieldName,
    String? date,
    double? days,
    double? rate,
    bool? paid,
    String? note,
  }) {
    return LabourRecord(
      id: id,
      worker: worker ?? this.worker,
      workType: workType ?? this.workType,
      fieldName: fieldName ?? this.fieldName,
      date: date ?? this.date,
      days: days ?? this.days,
      rate: rate ?? this.rate,
      paid: paid ?? this.paid,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'worker': worker,
        'workType': workType,
        'fieldName': fieldName,
        'date': date,
        'days': days,
        'rate': rate,
        'paid': paid,
        'note': note,
      };

  factory LabourRecord.fromJson(Map<String, dynamic> j) => LabourRecord(
        id: (j['id'] ?? '').toString(),
        worker: (j['worker'] ?? '').toString(),
        workType: (j['workType'] ?? 'Other').toString(),
        fieldName: (j['fieldName'] ?? '').toString(),
        date: (j['date'] ?? '').toString(),
        days: ((j['days'] ?? 0) as num).toDouble(),
        rate: ((j['rate'] ?? 0) as num).toDouble(),
        paid: j['paid'] == true,
        note: (j['note'] ?? '').toString(),
      );
}

/// Stores the farmer's hired-labour records on the phone, per user.
///
/// Labour is a cost, so [totalCost] is counted exactly once inside
/// `ExpenseStore.totalExpense()`.
class LabourStore {
  static String _key(String phone) => 'labour_$phone';

  static int _seq = 0;

  /// Work types offered on the Add-labour form.
  static const List<String> workTypes = [
    'Sowing',
    'Weeding',
    'Spraying',
    'Fertilizer',
    'Harvest',
    'Irrigation',
    'Other',
  ];

  static Future<List<LabourRecord>> load() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_key(phone));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => LabourRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> _save(List<LabourRecord> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _key(phone),
      jsonEncode(list.map((r) => r.toJson()).toList()),
    );
  }

  /// Adds a labour record and returns the stored copy (with its id).
  static Future<LabourRecord> add({
    required String worker,
    required String workType,
    String fieldName = '',
    required String date,
    required double days,
    required double rate,
    bool paid = false,
    String note = '',
  }) async {
    final list = await load();
    final seq = _seq++;
    final id = '${DateTime.now().microsecondsSinceEpoch}-$seq';
    final record = LabourRecord(
      id: id,
      worker: worker.trim(),
      workType: workType,
      fieldName: fieldName.trim(),
      date: date,
      days: days,
      rate: rate,
      paid: paid,
      note: note.trim(),
    );
    list.add(record);
    await _save(list);
    return record;
  }

  static Future<void> update(LabourRecord record) async {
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

  static Future<void> togglePaid(String id) async {
    final list = await load();
    final index = list.indexWhere((r) => r.id == id);
    if (index == -1) return;
    list[index] = list[index].copyWith(paid: !list[index].paid);
    await _save(list);
  }

  /// Newest first, for the list screen.
  static Future<List<LabourRecord>> sorted() async {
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

  /// Every labour cost, counted once by the money model.
  static Future<double> totalCost() async {
    final list = await load();
    double total = 0;
    for (final r in list) {
      total += r.amount;
    }
    return total;
  }

  /// Money still owed to workers (records not yet marked paid).
  static Future<double> unpaidTotal() async {
    final list = await load();
    double total = 0;
    for (final r in list) {
      if (!r.paid) total += r.amount;
    }
    return total;
  }

  /// Cost grouped by work type, for the summary chips.
  static Future<Map<String, double>> byWorkType() async {
    final list = await load();
    final map = <String, double>{};
    for (final r in list) {
      map[r.workType] = (map[r.workType] ?? 0) + r.amount;
    }
    return map;
  }
}
