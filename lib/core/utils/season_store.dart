import 'dart:convert';
import '../services/cloud_store.dart';

import 'date_helpers.dart';
import 'user_store.dart';

/// A named farming season (Rabi, Kharif, Zaid or a custom one).
///
/// Dates use the app's stored format ("01 Oct 2026") so they read the same as
/// every other record. A season is only a label + a date range: it never moves
/// or deletes records.
class Season {
  final String id;
  final String name;
  final String type;
  final String startDate;
  final String endDate;
  final String note;

  const Season({
    required this.id,
    required this.name,
    required this.type,
    required this.startDate,
    required this.endDate,
    this.note = '',
  });

  DateTime? get start => DateHelpers.parse(startDate);
  DateTime? get end => DateHelpers.parse(endDate);

  /// True when [date] falls inside this season. An unset side is open-ended.
  bool contains(DateTime date) {
    final from = start;
    final to = end;
    if (from != null && date.isBefore(from)) return false;
    if (to != null && date.isAfter(to)) return false;
    return true;
  }

  /// A copy with any of the fields replaced. [id] is never changed.
  Season copyWith({
    String? name,
    String? type,
    String? startDate,
    String? endDate,
    String? note,
  }) {
    return Season(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'startDate': startDate,
        'endDate': endDate,
        'note': note,
      };

  factory Season.fromJson(Map<String, dynamic> j) => Season(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        type: (j['type'] ?? 'Custom').toString(),
        startDate: (j['startDate'] ?? '').toString(),
        endDate: (j['endDate'] ?? '').toString(),
        note: (j['note'] ?? '').toString(),
      );
}

/// Stores the farmer's seasons on the phone, per user.
///
/// The current season is kept as its own key so dashboards and reports can
/// ask for the active period without loading the whole list every time.
class SeasonStore {
  static String _key(String phone) => 'seasons_$phone';
  static String _currentKey(String phone) => 'current_season_$phone';

  static int _seq = 0;

  /// Types offered on the Add / Edit form.
  static const List<String> types = ['Rabi', 'Kharif', 'Zaid', 'Custom'];

  /// "Rabi 2026-27" for a Rabi that starts in [startYear].
  static String rabiName(int startYear) =>
      'Rabi $startYear-${((startYear + 1) % 100).toString().padLeft(2, '0')}';

  /// Preset seasons around [now], used for the one-tap "add current season"
  /// action and to pre-fill the Add form. Rabi runs Oct–Mar, Kharif Apr–Sep and
  /// Zaid Mar–Jun (the short summer season).
  static List<Season> suggestions({DateTime? now}) {
    final n = now ?? DateTime.now();
    final year = n.year;
    // Rabi starting in the previous year is still running in Jan–Mar; from
    // April onwards the next Rabi starts later this year.
    final rabiStart = n.month >= 4 ? year : year - 1;
    return [
      Season(
        id: 'suggest-rabi-$rabiStart',
        name: rabiName(rabiStart),
        type: 'Rabi',
        startDate: DateHelpers.format(DateTime(rabiStart, 10, 1)),
        endDate: DateHelpers.format(DateTime(rabiStart + 1, 3, 31)),
      ),
      Season(
        id: 'suggest-kharif-$year',
        name: 'Kharif $year',
        type: 'Kharif',
        startDate: DateHelpers.format(DateTime(year, 4, 1)),
        endDate: DateHelpers.format(DateTime(year, 9, 30)),
      ),
      Season(
        id: 'suggest-zaid-$year',
        name: 'Zaid $year',
        type: 'Zaid',
        startDate: DateHelpers.format(DateTime(year, 3, 1)),
        endDate: DateHelpers.format(DateTime(year, 6, 30)),
      ),
    ];
  }

  /// The season that is running right now (Rabi in Oct–Mar, Kharif Apr–Sep).
  static Season currentSuggestion({DateTime? now}) {
    final n = now ?? DateTime.now();
    final rabiStart = n.month >= 4 ? n.year : n.year - 1;
    if (n.month >= 10 || n.month <= 3) {
      return Season(
        id: 'suggest-rabi-$rabiStart',
        name: rabiName(rabiStart),
        type: 'Rabi',
        startDate: DateHelpers.format(DateTime(rabiStart, 10, 1)),
        endDate: DateHelpers.format(DateTime(rabiStart + 1, 3, 31)),
      );
    }
    return Season(
      id: 'suggest-kharif-${n.year}',
      name: 'Kharif ${n.year}',
      type: 'Kharif',
      startDate: DateHelpers.format(DateTime(n.year, 4, 1)),
      endDate: DateHelpers.format(DateTime(n.year, 9, 30)),
    );
  }

  /// All seasons, newest first (by start date; seasons without dates last).
  static Future<List<Season>> load() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_key(phone));
    if (raw == null) return [];
    final list = (jsonDecode(raw) as List)
        .map((e) => Season.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    _sort(list);
    return list;
  }

  static void _sort(List<Season> list) {
    list.sort((a, b) {
      final da = a.start;
      final db = b.start;
      if (da == null && db == null) return a.name.compareTo(b.name);
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
  }

  static Future<void> _save(List<Season> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _key(phone),
      jsonEncode(list.map((s) => s.toJson()).toList()),
    );
  }

  /// The season selected by the farmer. When no pointer is stored yet but
  /// seasons exist, the newest one becomes current automatically.
  static Future<Season?> current() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return null;
    final list = await load();
    if (list.isEmpty) return null;

    final prefs = await CloudStore.getInstance();
    final id = prefs.getString(_currentKey(phone));
    for (final s in list) {
      if (s.id == id) return s;
    }
    final latest = list.first;
    await prefs.setString(_currentKey(phone), latest.id);
    return latest;
  }

  static Future<void> setCurrent(String id) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(_currentKey(phone), id);
  }

  /// Adds a season. When there is no current season yet the new one becomes
  /// current, so the dashboard/reports start using it straight away.
  static Future<Season> add({
    required String name,
    required String type,
    required String startDate,
    required String endDate,
    String note = '',
  }) async {
    final phone = await UserStore.getLoggedInPhone();
    final list = await load();
    final seq = _seq++;
    final record = Season(
      id: '${DateTime.now().microsecondsSinceEpoch}-$seq',
      name: name.trim(),
      type: type,
      startDate: startDate,
      endDate: endDate,
      note: note.trim(),
    );
    list.add(record);
    await _save(list);

    if (phone != null) {
      final prefs = await CloudStore.getInstance();
      final current = prefs.getString(_currentKey(phone));
      if (current == null || current.isEmpty) {
        await prefs.setString(_currentKey(phone), record.id);
      }
    }
    return record;
  }

  static Future<void> update(Season season) async {
    final list = await load();
    final index = list.indexWhere((s) => s.id == season.id);
    if (index == -1) return;
    list[index] = season;
    await _save(list);
  }

  /// Deletes a season (never any records). If it was the current season the
  /// pointer is cleared, and [current] picks the next newest one.
  static Future<void> delete(String id) async {
    final list = await load();
    list.removeWhere((s) => s.id == id);
    await _save(list);

    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    if (prefs.getString(_currentKey(phone)) == id) {
      await prefs.remove(_currentKey(phone));
    }
  }
}
