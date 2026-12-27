import 'dart:convert';
import '../services/cloud_store.dart';

import 'date_helpers.dart';
import 'user_store.dart';

/// A planned water turn (warabandi) for one field.
///
/// This is only a plan: it says which field gets water, from where, on which
/// day and for how long. Marking a turn done or missed never touches the
/// irrigation records — it just updates the plan's status.
class WaterTurn {
  final String id;
  final String fieldId;
  final String fieldName;
  final String source;
  final String date;
  final String startTime;
  final double hours;
  final String status;
  final String note;

  const WaterTurn({
    required this.id,
    required this.fieldId,
    required this.fieldName,
    required this.source,
    required this.date,
    required this.startTime,
    required this.hours,
    this.status = 'Scheduled',
    this.note = '',
  });

  DateTime? get day => DateHelpers.parse(date);

  bool get isDone => status == 'Done';
  bool get isMissed => status == 'Missed';
  bool get isScheduled => status == 'Scheduled';

  WaterTurn copyWith({
    String? fieldId,
    String? fieldName,
    String? source,
    String? date,
    String? startTime,
    double? hours,
    String? status,
    String? note,
  }) {
    return WaterTurn(
      id: id,
      fieldId: fieldId ?? this.fieldId,
      fieldName: fieldName ?? this.fieldName,
      source: source ?? this.source,
      date: date ?? this.date,
      startTime: startTime ?? this.startTime,
      hours: hours ?? this.hours,
      status: status ?? this.status,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'fieldId': fieldId,
        'fieldName': fieldName,
        'source': source,
        'date': date,
        'startTime': startTime,
        'hours': hours,
        'status': status,
        'note': note,
      };

  factory WaterTurn.fromJson(Map<String, dynamic> j) => WaterTurn(
        id: (j['id'] ?? '').toString(),
        fieldId: (j['fieldId'] ?? '').toString(),
        fieldName: (j['fieldName'] ?? '').toString(),
        source: (j['source'] ?? 'Canal').toString(),
        date: (j['date'] ?? '').toString(),
        startTime: (j['startTime'] ?? '').toString(),
        hours: ((j['hours'] ?? 0) as num).toDouble(),
        status: (j['status'] ?? 'Scheduled').toString(),
        note: (j['note'] ?? '').toString(),
      );
}

/// Stores the farmer's planned water turns, per user.
/// Key: "water_turns_<phone>" → JSON list of turns.
class WaterTurnStore {
  static String _key(String phone) => 'water_turns_$phone';

  static int _seq = 0;

  /// Water sources offered on the form.
  static const List<String> sources = ['Canal', 'Tubewell', 'Rain'];

  /// Turn statuses.
  static const List<String> statuses = ['Scheduled', 'Done', 'Missed'];

  /// All turns, newest first (turns without a date last).
  static Future<List<WaterTurn>> load() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_key(phone));
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List)
        .map((e) => WaterTurn.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    _sortDescending(list);
    return list;
  }

  static void _sortDescending(List<WaterTurn> list) {
    list.sort((a, b) {
      final da = a.day;
      final db = b.day;
      if (da == null && db == null) return b.startTime.compareTo(a.startTime);
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
  }

  static Future<void> _save(List<WaterTurn> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _key(phone),
      jsonEncode(list.map((t) => t.toJson()).toList()),
    );
  }

  static Future<WaterTurn> add({
    required String fieldId,
    required String fieldName,
    required String source,
    required String date,
    required String startTime,
    required double hours,
    String status = 'Scheduled',
    String note = '',
  }) async {
    final list = await load();
    final seq = _seq++;
    final record = WaterTurn(
      id: '${DateTime.now().microsecondsSinceEpoch}-$seq',
      fieldId: fieldId,
      fieldName: fieldName,
      source: source,
      date: date,
      startTime: startTime,
      hours: hours,
      status: status,
      note: note.trim(),
    );
    list.add(record);
    await _save(list);
    return record;
  }

  static Future<void> update(WaterTurn turn) async {
    final list = await load();
    final index = list.indexWhere((t) => t.id == turn.id);
    if (index == -1) return;
    list[index] = turn;
    await _save(list);
  }

  static Future<void> setStatus(String id, String status) async {
    final list = await load();
    final index = list.indexWhere((t) => t.id == id);
    if (index == -1) return;
    list[index] = list[index].copyWith(status: status);
    await _save(list);
  }

  static Future<void> delete(String id) async {
    final list = await load();
    list.removeWhere((t) => t.id == id);
    await _save(list);
  }

  static Future<List<WaterTurn>> forField(String fieldId) async {
    final list = await load();
    return list.where((t) => t.fieldId == fieldId).toList();
  }

  /// Scheduled turns falling between today and [days] days from now (inclusive),
  /// soonest first.
  static Future<List<WaterTurn>> upcoming({
    DateTime? now,
    int days = 7,
  }) async {
    final today = now ?? DateTime.now();
    final from = DateTime(today.year, today.month, today.day);
    final to = from.add(Duration(days: days));
    final list = await load();
    final result = list.where((t) {
      if (!t.isScheduled) return false;
      final d = t.day;
      if (d == null) return false;
      final day = DateTime(d.year, d.month, d.day);
      return !day.isBefore(from) && !day.isAfter(to);
    }).toList();
    result.sort((a, b) => a.day!.compareTo(b.day!));
    return result;
  }
}
