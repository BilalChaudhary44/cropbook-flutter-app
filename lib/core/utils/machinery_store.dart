import 'dart:convert';
import '../services/cloud_store.dart';
import 'user_store.dart';
import 'date_helpers.dart';

/// One owned machine or implement: tractor, trolley, tube well and so on.
///
/// Purchase cost is a one-off investment and is **not** counted in the season
/// profit — running costs (fuel) are, through [FuelRecord].
class MachineItem {
  final String id;
  final String name;
  final String type;
  final String model;
  final int year;
  final double purchaseCost;
  final bool active;
  final String note;

  const MachineItem({
    required this.id,
    required this.name,
    required this.type,
    this.model = '',
    this.year = 0,
    this.purchaseCost = 0,
    this.active = true,
    this.note = '',
  });

  MachineItem copyWith({
    String? name,
    String? type,
    String? model,
    int? year,
    double? purchaseCost,
    bool? active,
    String? note,
  }) {
    return MachineItem(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      model: model ?? this.model,
      year: year ?? this.year,
      purchaseCost: purchaseCost ?? this.purchaseCost,
      active: active ?? this.active,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'model': model,
        'year': year,
        'purchaseCost': purchaseCost,
        'active': active,
        'note': note,
      };

  factory MachineItem.fromJson(Map<String, dynamic> j) => MachineItem(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        type: (j['type'] ?? 'Other').toString(),
        model: (j['model'] ?? '').toString(),
        year: ((j['year'] ?? 0) as num).toInt(),
        purchaseCost: ((j['purchaseCost'] ?? 0) as num).toDouble(),
        active: j['active'] != false,
        note: (j['note'] ?? '').toString(),
      );
}

/// One diesel/fuel entry for a machine: litres bought × price per litre.
///
/// The cost (`litres × rate`) is a real running cost and is counted exactly
/// once by `ExpenseStore.totalExpense()` via [MachineryStore.totalFuelCost].
class FuelRecord {
  final String id;
  final String machineId;
  final String date;
  final double litres;
  final double ratePerLitre;
  final double hours;
  final String fieldName;
  final String note;

  const FuelRecord({
    required this.id,
    required this.machineId,
    required this.date,
    required this.litres,
    required this.ratePerLitre,
    this.hours = 0,
    this.fieldName = '',
    this.note = '',
  });

  double get cost => litres * ratePerLitre;

  FuelRecord copyWith({
    String? date,
    double? litres,
    double? ratePerLitre,
    double? hours,
    String? fieldName,
    String? note,
  }) {
    return FuelRecord(
      id: id,
      machineId: machineId,
      date: date ?? this.date,
      litres: litres ?? this.litres,
      ratePerLitre: ratePerLitre ?? this.ratePerLitre,
      hours: hours ?? this.hours,
      fieldName: fieldName ?? this.fieldName,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'machineId': machineId,
        'date': date,
        'litres': litres,
        'ratePerLitre': ratePerLitre,
        'hours': hours,
        'fieldName': fieldName,
        'note': note,
      };

  factory FuelRecord.fromJson(Map<String, dynamic> j) => FuelRecord(
        id: (j['id'] ?? '').toString(),
        machineId: (j['machineId'] ?? '').toString(),
        date: (j['date'] ?? '').toString(),
        litres: ((j['litres'] ?? 0) as num).toDouble(),
        ratePerLitre: ((j['ratePerLitre'] ?? 0) as num).toDouble(),
        hours: ((j['hours'] ?? 0) as num).toDouble(),
        fieldName: (j['fieldName'] ?? '').toString(),
        note: (j['note'] ?? '').toString(),
      );
}

/// Stores the farmer's machines and their fuel log on the phone, per user.
///
/// Fuel cost is a running cost, so [totalFuelCost] is counted exactly once
/// inside `ExpenseStore.totalExpense()`. Purchase cost stays out of the
/// season profit (it is an investment, not a seasonal expense).
class MachineryStore {
  static String _machineKey(String phone) => 'machines_$phone';
  static String _fuelKey(String phone) => 'fuel_$phone';

  static int _seq = 0;

  static String _newId() {
    final seq = _seq++;
    return '${DateTime.now().microsecondsSinceEpoch}-$seq';
  }

  /// Machine types offered on the Add-machine form.
  static const List<String> machineTypes = [
    'Tractor',
    'Trolley',
    'Tube well',
    'Harvester',
    'Plough',
    'Harrow',
    'Cultivator',
    'Seeder',
    'Rotavator',
    'Sprayer',
    'Other',
  ];

  // ---------------- machines ----------------

  static Future<List<MachineItem>> load() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_machineKey(phone));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => MachineItem.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> _save(List<MachineItem> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _machineKey(phone),
      jsonEncode(list.map((r) => r.toJson()).toList()),
    );
  }

  static Future<MachineItem?> getMachine(String id) async {
    final list = await load();
    for (final m in list) {
      if (m.id == id) return m;
    }
    return null;
  }

  static Future<MachineItem> add({
    required String name,
    required String type,
    String model = '',
    int year = 0,
    double purchaseCost = 0,
    bool active = true,
    String note = '',
  }) async {
    final list = await load();
    final item = MachineItem(
      id: _newId(),
      name: name.trim(),
      type: type,
      model: model.trim(),
      year: year,
      purchaseCost: purchaseCost,
      active: active,
      note: note.trim(),
    );
    list.add(item);
    await _save(list);
    return item;
  }

  static Future<void> update(MachineItem item) async {
    final list = await load();
    final index = list.indexWhere((m) => m.id == item.id);
    if (index == -1) return;
    list[index] = item;
    await _save(list);
  }

  /// Deleting a machine also removes its fuel log, so no orphan records stay
  /// behind in the money model.
  static Future<void> delete(String id) async {
    final list = await load();
    list.removeWhere((m) => m.id == id);
    await _save(list);

    final fuel = await fuelLog();
    fuel.removeWhere((f) => f.machineId == id);
    await _saveFuel(fuel);
  }

  static Future<MachineItem?> get(String id) => getMachine(id);

  // ---------------- fuel log ----------------

  static Future<List<FuelRecord>> fuelLog() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_fuelKey(phone));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => FuelRecord.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> _saveFuel(List<FuelRecord> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _fuelKey(phone),
      jsonEncode(list.map((r) => r.toJson()).toList()),
    );
  }

  static Future<FuelRecord> addFuel({
    required String machineId,
    required String date,
    required double litres,
    required double ratePerLitre,
    double hours = 0,
    String fieldName = '',
    String note = '',
  }) async {
    final list = await fuelLog();
    final record = FuelRecord(
      id: _newId(),
      machineId: machineId,
      date: date,
      litres: litres,
      ratePerLitre: ratePerLitre,
      hours: hours,
      fieldName: fieldName.trim(),
      note: note.trim(),
    );
    list.add(record);
    await _saveFuel(list);
    return record;
  }

  static Future<void> updateFuel(FuelRecord record) async {
    final list = await fuelLog();
    final index = list.indexWhere((f) => f.id == record.id);
    if (index == -1) return;
    list[index] = record;
    await _saveFuel(list);
  }

  static Future<void> deleteFuel(String id) async {
    final list = await fuelLog();
    list.removeWhere((f) => f.id == id);
    await _saveFuel(list);
  }

  /// Fuel entries for one machine, newest first.
  static Future<List<FuelRecord>> fuelFor(String machineId) async {
    final list = await fuelLog();
    list.retainWhere((f) => f.machineId == machineId);
    _sortFuel(list);
    return list;
  }

  /// Every fuel entry, newest first.
  static Future<List<FuelRecord>> sortedFuel() async {
    final list = await fuelLog();
    _sortFuel(list);
    return list;
  }

  static void _sortFuel(List<FuelRecord> list) {
    list.sort((a, b) {
      final da = DateHelpers.parse(a.date);
      final db = DateHelpers.parse(b.date);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
  }

  /// Total diesel/fuel money spent, counted once by the money model.
  static Future<double> totalFuelCost() async {
    final list = await fuelLog();
    double total = 0;
    for (final f in list) {
      total += f.cost;
    }
    return total;
  }

  /// Total litres used (for the summary chip).
  static Future<double> totalLitres() async {
    final list = await fuelLog();
    double total = 0;
    for (final f in list) {
      total += f.litres;
    }
    return total;
  }

  /// Total running hours logged, for one machine or all when id is empty.
  static Future<double> totalHours([String machineId = '']) async {
    final list = await fuelLog();
    double total = 0;
    for (final f in list) {
      if (machineId.isEmpty || f.machineId == machineId) total += f.hours;
    }
    return total;
  }
}
