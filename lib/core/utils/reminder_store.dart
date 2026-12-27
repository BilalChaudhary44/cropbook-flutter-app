import 'dart:convert';
import '../services/cloud_store.dart';
import 'user_store.dart';

/// A single farm reminder the farmer wants to be notified about.
///
/// Examples: "Irrigate Field A at 6:00 PM", "Apply urea to Field B",
/// "Collect payment from Sahiwal Ginners".
class Reminder {
  final String id;
  final String title;
  final String type; // irrigation | fertilizer | spray | harvest | payment | custom
  final String fieldName;
  final DateTime due;
  final String note;
  final bool done;
  final bool read;
  final int notifId;

  const Reminder({
    required this.id,
    required this.title,
    required this.type,
    required this.due,
    this.fieldName = '',
    this.note = '',
    this.done = false,
    this.read = false,
    required this.notifId,
  });

  Reminder copyWith({
    String? title,
    String? type,
    String? fieldName,
    DateTime? due,
    String? note,
    bool? done,
    bool? read,
  }) {
    return Reminder(
      id: id,
      title: title ?? this.title,
      type: type ?? this.type,
      fieldName: fieldName ?? this.fieldName,
      due: due ?? this.due,
      note: note ?? this.note,
      done: done ?? this.done,
      read: read ?? this.read,
      notifId: notifId,
    );
  }

  bool get isPast => due.isBefore(DateTime.now());

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type,
        'fieldName': fieldName,
        'due': due.toIso8601String(),
        'note': note,
        'done': done,
        'read': read,
        'notifId': notifId,
      };

  factory Reminder.fromJson(Map<String, dynamic> j) => Reminder(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        type: (j['type'] ?? 'custom').toString(),
        fieldName: (j['fieldName'] ?? '').toString(),
        due: DateTime.tryParse((j['due'] ?? '').toString()) ?? DateTime.now(),
        note: (j['note'] ?? '').toString(),
        done: j['done'] == true,
        read: j['read'] == true,
        notifId: (j['notifId'] as num?)?.toInt() ??
            ((j['id'] ?? '').hashCode & 0x7fffffff),
      );
}

/// Stores the farmer's reminders on the phone, per user.
class ReminderStore {
  static String _key(String phone) => 'reminders_$phone';

  static int _seq = 0;

  static Future<List<Reminder>> load() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_key(phone));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Reminder.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> _save(List<Reminder> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _key(phone),
      jsonEncode(list.map((r) => r.toJson()).toList()),
    );
  }

  /// Adds a reminder and returns the stored copy (with its generated id).
  static Future<Reminder> add({
    required String title,
    required String type,
    required DateTime due,
    String fieldName = '',
    String note = '',
  }) async {
    final list = await load();
    final now = DateTime.now().microsecondsSinceEpoch;
    final seq = _seq++;
    final id = '$now-$seq';
    final reminder = Reminder(
      id: id,
      title: title.trim(),
      type: type,
      fieldName: fieldName.trim(),
      due: due,
      note: note.trim(),
      notifId: (now + seq) % 0x7fffffff,
    );
    list.add(reminder);
    await _save(list);
    return reminder;
  }

  static Future<void> update(Reminder reminder) async {
    final list = await load();
    final index = list.indexWhere((r) => r.id == reminder.id);
    if (index == -1) return;
    list[index] = reminder;
    await _save(list);
  }

  static Future<void> delete(String id) async {
    final list = await load();
    list.removeWhere((r) => r.id == id);
    await _save(list);
  }

  static Future<void> markRead(String id) async {
    final list = await load();
    final index = list.indexWhere((r) => r.id == id);
    if (index == -1) return;
    list[index] = list[index].copyWith(read: true);
    await _save(list);
  }

  static Future<void> markAllRead() async {
    final list = await load();
    await _save([for (final r in list) r.copyWith(read: true)]);
  }

  static Future<void> toggleDone(String id) async {
    final list = await load();
    final index = list.indexWhere((r) => r.id == id);
    if (index == -1) return;
    list[index] = list[index].copyWith(done: !list[index].done);
    await _save(list);
  }

  /// All reminders sorted so the most relevant come first:
  /// pending + soonest due at the top, done ones at the bottom.
  static Future<List<Reminder>> sorted() async {
    final list = await load();
    list.sort((a, b) {
      if (a.done != b.done) return a.done ? 1 : -1;
      return a.due.compareTo(b.due);
    });
    return list;
  }

  /// Reminders that are still pending and due in the future.
  static Future<List<Reminder>> upcoming() async {
    final list = await load();
    return list
        .where((r) => !r.done && r.due.isAfter(DateTime.now()))
        .toList()
      ..sort((a, b) => a.due.compareTo(b.due));
  }

  /// Number of reminders the farmer has not opened yet.
  static Future<int> unreadCount() async {
    final list = await load();
    return list.where((r) => !r.read).length;
  }
}
