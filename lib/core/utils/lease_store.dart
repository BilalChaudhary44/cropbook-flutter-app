import 'dart:convert';
import '../services/cloud_store.dart';
import 'user_store.dart';
import 'date_helpers.dart';

/// One land-lease (or batai/share-cropping) agreement with a landlord.
///
/// The rent the farmer owes is a cost and [LeaseStore.totalPayable] is counted
/// exactly once by `ExpenseStore.totalExpense()`. Payments already made are
/// tracked so the outstanding amount is always visible.
class LeaseRecord {
  final String id;
  final String landlord;
  final String phone;
  final String fieldName;
  final double area;
  final String areaUnit;
  final String type; // Cash rent | Batai (share) | Lease
  final double rent; // total rent for the period (cash) or agreed value
  final double sharePercent; // for Batai: farmer's share of the produce
  final String startDate;
  final String endDate;
  final double paid;
  final String note;
  final String photoPath; // saved path of the agreement picture, '' if none

  const LeaseRecord({
    required this.id,
    required this.landlord,
    this.phone = '',
    required this.fieldName,
    this.area = 0,
    this.areaUnit = 'acre',
    this.type = 'Cash rent',
    this.rent = 0,
    this.sharePercent = 0,
    required this.startDate,
    this.endDate = '',
    this.paid = 0,
    this.note = '',
    this.photoPath = '',
  });

  double get outstanding => (rent - paid).clamp(0, double.infinity);
  bool get settled => paid >= rent && rent > 0;

  LeaseRecord copyWith({
    String? landlord,
    String? phone,
    String? fieldName,
    double? area,
    String? areaUnit,
    String? type,
    double? rent,
    double? sharePercent,
    String? startDate,
    String? endDate,
    double? paid,
    String? note,
    String? photoPath,
  }) {
    return LeaseRecord(
      id: id,
      landlord: landlord ?? this.landlord,
      phone: phone ?? this.phone,
      fieldName: fieldName ?? this.fieldName,
      area: area ?? this.area,
      areaUnit: areaUnit ?? this.areaUnit,
      type: type ?? this.type,
      rent: rent ?? this.rent,
      sharePercent: sharePercent ?? this.sharePercent,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      paid: paid ?? this.paid,
      note: note ?? this.note,
      photoPath: photoPath ?? this.photoPath,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'landlord': landlord,
        'phone': phone,
        'fieldName': fieldName,
        'area': area,
        'areaUnit': areaUnit,
        'type': type,
        'rent': rent,
        'sharePercent': sharePercent,
        'startDate': startDate,
        'endDate': endDate,
        'paid': paid,
        'note': note,
        'photoPath': photoPath,
      };

  factory LeaseRecord.fromJson(Map<String, dynamic> j) => LeaseRecord(
        id: (j['id'] ?? '').toString(),
        landlord: (j['landlord'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        fieldName: (j['fieldName'] ?? '').toString(),
        area: ((j['area'] ?? 0) as num).toDouble(),
        areaUnit: (j['areaUnit'] ?? 'acre').toString(),
        type: (j['type'] ?? 'Cash rent').toString(),
        rent: ((j['rent'] ?? 0) as num).toDouble(),
        sharePercent: ((j['sharePercent'] ?? 0) as num).toDouble(),
        startDate: (j['startDate'] ?? '').toString(),
        endDate: (j['endDate'] ?? '').toString(),
        paid: ((j['paid'] ?? 0) as num).toDouble(),
        note: (j['note'] ?? '').toString(),
        photoPath: (j['photoPath'] ?? '').toString(),
      );
}

/// Stores the farmer's land-lease agreements on the phone, per user.
///
/// [totalPayable] is the full rent the farmer owes for every agreement and is
/// counted exactly once inside `ExpenseStore.totalExpense()` — the same way
/// credit payables are.
class LeaseStore {
  static String _key(String phone) => 'leases_$phone';

  static int _seq = 0;

  /// Agreement types offered on the Add form.
  static const List<String> types = ['Cash rent', 'Batai (share)', 'Lease'];

  static Future<List<LeaseRecord>> load() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_key(phone));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => LeaseRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> _save(List<LeaseRecord> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _key(phone),
      jsonEncode(list.map((r) => r.toJson()).toList()),
    );
  }

  static Future<LeaseRecord?> get(String id) async {
    final list = await load();
    for (final r in list) {
      if (r.id == id) return r;
    }
    return null;
  }

  static Future<LeaseRecord> add({
    required String landlord,
    String phone = '',
    required String fieldName,
    double area = 0,
    String areaUnit = 'acre',
    String type = 'Cash rent',
    double rent = 0,
    double sharePercent = 0,
    required String startDate,
    String endDate = '',
    double paid = 0,
    String note = '',
    String photoPath = '',
  }) async {
    final list = await load();
    final seq = _seq++;
    final id = '${DateTime.now().microsecondsSinceEpoch}-$seq';
    final record = LeaseRecord(
      id: id,
      landlord: landlord.trim(),
      phone: phone.trim(),
      fieldName: fieldName.trim(),
      area: area,
      areaUnit: areaUnit,
      type: type,
      rent: rent,
      sharePercent: sharePercent,
      startDate: startDate,
      endDate: endDate,
      paid: paid,
      note: note.trim(),
      photoPath: photoPath,
    );
    list.add(record);
    await _save(list);
    return record;
  }

  static Future<void> update(LeaseRecord record) async {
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

  /// Adds [amount] to what has already been paid on an agreement (capped at
  /// the full rent so the outstanding amount never goes negative).
  static Future<void> addPayment(String id, double amount) async {
    final list = await load();
    final index = list.indexWhere((r) => r.id == id);
    if (index == -1) return;
    final record = list[index];
    final newPaid =
        (record.paid + amount).clamp(0, record.rent).toDouble();
    list[index] = record.copyWith(paid: newPaid);
    await _save(list);
  }

  /// Marks an agreement as fully paid.
  static Future<void> markSettled(String id) async {
    final list = await load();
    final index = list.indexWhere((r) => r.id == id);
    if (index == -1) return;
    list[index] = list[index].copyWith(paid: list[index].rent);
    await _save(list);
  }

  /// Newest first (by start date), for the list screen.
  static Future<List<LeaseRecord>> sorted() async {
    final list = await load();
    list.sort((a, b) {
      final da = DateHelpers.parse(a.startDate);
      final db = DateHelpers.parse(b.startDate);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
    return list;
  }

  /// Full rent owed across every agreement, counted once by the money model.
  static Future<double> totalPayable() async {
    final list = await load();
    double total = 0;
    for (final r in list) {
      total += r.rent;
    }
    return total;
  }

  /// Rent still outstanding on the agreements.
  static Future<double> outstanding() async {
    final list = await load();
    double total = 0;
    for (final r in list) {
      total += r.outstanding;
    }
    return total;
  }

  /// Total land under lease, in acres (unit-aware).
  static Future<double> leasedAcres() async {
    final list = await load();
    double total = 0;
    for (final r in list) {
      total += _toAcres(r.area, r.areaUnit);
    }
    return total;
  }

  static double _toAcres(double value, String unit) {
    switch (unit.trim().toLowerCase()) {
      case 'kanal':
      case 'kanals':
        return value * 0.125;
      case 'marla':
      case 'marlas':
        return value * 0.00625;
      case 'hectare':
      case 'hectares':
        return value * 2.47105;
      default:
        return value;
    }
  }
}
