import 'dart:convert';
import '../services/cloud_store.dart';
import 'user_store.dart';
import 'date_helpers.dart';

/// One credit (udhaar) entry — money the farmer owes someone, or money someone
/// owes the farmer.
///
/// [type] is either [CreditStore.payable] ("I owe") or
/// [CreditStore.receivable] ("owed to me"). [paid] is how much of [amount] has
/// been settled so far, so the same record tracks partial payments.
class CreditEntry {
  final String id;
  final String person;
  final String phone;
  final String type;
  final double amount;
  final double paid;
  final String date;
  final String dueDate;
  final String fieldName;
  final String note;

  const CreditEntry({
    required this.id,
    required this.person,
    this.phone = '',
    required this.type,
    required this.amount,
    this.paid = 0,
    required this.date,
    this.dueDate = '',
    this.fieldName = '',
    this.note = '',
  });

  bool get isPayable => type == CreditStore.payable;

  double get outstanding {
    final left = amount - paid;
    return left < 0 ? 0 : left;
  }

  bool get settled => outstanding <= 0;

  Map<String, dynamic> toJson() => {
        'id': id,
        'person': person,
        'phone': phone,
        'type': type,
        'amount': amount,
        'paid': paid,
        'date': date,
        'dueDate': dueDate,
        'fieldName': fieldName,
        'note': note,
      };

  factory CreditEntry.fromJson(Map<String, dynamic> j) => CreditEntry(
        id: (j['id'] ?? '').toString(),
        person: (j['person'] ?? '').toString(),
        phone: (j['phone'] ?? '').toString(),
        type: (j['type'] ?? CreditStore.payable).toString(),
        amount: ((j['amount'] ?? 0) as num).toDouble(),
        paid: ((j['paid'] ?? 0) as num).toDouble(),
        date: (j['date'] ?? '').toString(),
        dueDate: (j['dueDate'] ?? '').toString(),
        fieldName: (j['fieldName'] ?? '').toString(),
        note: (j['note'] ?? '').toString(),
      );
}

/// Stores the farmer's credit ledger on the phone, per user.
///
/// MONEY MODEL
/// -------------
/// A [payable] is a cost the farmer has taken on, so its full [CreditEntry]
/// amount is counted once in `ExpenseStore.totalExpense()` — exactly like an
/// expense paid by "Credit". A [receivable] becomes income only as it is
/// actually received, so only the [CreditEntry.paid] part counts in
/// `ExpenseStore.totalIncome()`; the rest stays as an outstanding receivable.
class CreditStore {
  static String _key(String phone) => 'credits_$phone';

  static int _seq = 0;

  /// "I owe" — the farmer must pay someone.
  static const String payable = 'payable';

  /// "Owed to me" — someone must pay the farmer.
  static const String receivable = 'receivable';

  static Future<List<CreditEntry>> load() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_key(phone));
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => CreditEntry.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  static Future<void> _save(List<CreditEntry> list) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString(
      _key(phone),
      jsonEncode(list.map((e) => e.toJson()).toList()),
    );
  }

  /// Adds a credit entry and returns the stored copy (with its id).
  static Future<CreditEntry> add({
    required String person,
    String phone = '',
    required String type,
    required double amount,
    String date = '',
    String dueDate = '',
    String fieldName = '',
    String note = '',
  }) async {
    final list = await load();
    final seq = _seq++;
    final id = '${DateTime.now().microsecondsSinceEpoch}-$seq';
    final entry = CreditEntry(
      id: id,
      person: person.trim(),
      phone: phone.trim(),
      type: type,
      amount: amount,
      date: date,
      dueDate: dueDate,
      fieldName: fieldName.trim(),
      note: note.trim(),
    );
    list.add(entry);
    await _save(list);
    return entry;
  }

  static Future<void> update(CreditEntry entry) async {
    final list = await load();
    final index = list.indexWhere((e) => e.id == entry.id);
    if (index == -1) return;
    list[index] = entry;
    await _save(list);
  }

  static Future<void> delete(String id) async {
    final list = await load();
    list.removeWhere((e) => e.id == id);
    await _save(list);
  }

  /// Adds [amount] to what has been paid, without going past the total.
  static Future<void> addPayment(String id, double amount) async {
    final list = await load();
    final index = list.indexWhere((e) => e.id == id);
    if (index == -1) return;
    final e = list[index];
    final paid = (e.paid + amount).clamp(0, e.amount).toDouble();
    list[index] = CreditEntry(
      id: e.id,
      person: e.person,
      phone: e.phone,
      type: e.type,
      amount: e.amount,
      paid: paid,
      date: e.date,
      dueDate: e.dueDate,
      fieldName: e.fieldName,
      note: e.note,
    );
    await _save(list);
  }

  /// Marks a record fully settled.
  static Future<void> settle(String id) async {
    final list = await load();
    final index = list.indexWhere((e) => e.id == id);
    if (index == -1) return;
    final e = list[index];
    list[index] = CreditEntry(
      id: e.id,
      person: e.person,
      phone: e.phone,
      type: e.type,
      amount: e.amount,
      paid: e.amount,
      date: e.date,
      dueDate: e.dueDate,
      fieldName: e.fieldName,
      note: e.note,
    );
    await _save(list);
  }

  /// Newest first, for the ledger screen.
  static Future<List<CreditEntry>> sorted() async {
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

  /// Total of everything the farmer owes (full amounts, settled or not).
  static Future<double> totalPayable() async {
    final list = await load();
    double total = 0;
    for (final e in list) {
      if (e.isPayable) total += e.amount;
    }
    return total;
  }

  /// Total already received from people who owe the farmer (realized income).
  static Future<double> totalReceived() async {
    final list = await load();
    double total = 0;
    for (final e in list) {
      if (!e.isPayable) total += e.paid;
    }
    return total;
  }

  /// Money still to be received from others (outstanding receivables).
  static Future<double> receivableOutstanding() async {
    final list = await load();
    double total = 0;
    for (final e in list) {
      if (!e.isPayable) total += e.outstanding;
    }
    return total;
  }

  /// Money the farmer still has to pay (outstanding payables).
  static Future<double> payableOutstanding() async {
    final list = await load();
    double total = 0;
    for (final e in list) {
      if (e.isPayable) total += e.outstanding;
    }
    return total;
  }
}
