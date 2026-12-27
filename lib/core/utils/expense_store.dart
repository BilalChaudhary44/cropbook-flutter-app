import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' show Firebase;

import '../services/cloud_store.dart';
import '../../features/expenses/expense_model.dart';
import '../../features/expenses/expense_repository.dart';
import 'user_store.dart';
import 'labour_store.dart';
import 'credit_store.dart';
import 'machinery_store.dart';
import 'pest_store.dart';
import 'lease_store.dart';

/// All financial data for the logged-in user.
///
/// Manual expenses are stored in Firestore at
/// users/{uid}/expenses when Firebase is available; otherwise they fall back
/// to the legacy local store so existing behavior still works.
class ExpenseStore {
  /// Sale statuses that count as realized (received) income.
  static const Set<String> _realizedStatuses = {'Paid'};
  static List<Map<String, dynamic>>? _cache;
  static DateTime? _cacheAt;
  static String? _cacheUid;

  static bool get _cloudMode =>
      Firebase.apps.isNotEmpty && FirebaseAuth.instance.currentUser != null;

  static ExpenseRepository get _repo => ExpenseRepository();

  static String _key(String phone) => 'expenses_$phone';

  static void _invalidateCache() {
    _cache = null;
    _cacheAt = null;
    _cacheUid = null;
  }

  static void resetCache() => _invalidateCache();

  /// Adds every record's [key] value from a JSON list stored under [raw].
  static double _sumRecords(String? raw, String key) {
    if (raw == null) return 0;
    double sum = 0;
    for (final e in jsonDecode(raw) as List) {
      sum += ((e[key] ?? 0) as num).toDouble();
    }
    return sum;
  }

  static List<Map<String, dynamic>> _decodeLegacy(String? raw) {
    if (raw == null) return <Map<String, dynamic>>[];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  static Future<void> _saveLegacy(
    CloudStore prefs,
    String key,
    List<Map<String, dynamic>> list,
  ) async {
    await prefs.setString(key, jsonEncode(list));
  }

  static Future<void> _mirrorToLegacy(List<Expense> items) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    final list = items.map((e) => e.toLegacyMap()).toList();
    await _saveLegacy(prefs, _key(phone), list);
  }

  // ===========================================================
  // EXPENSES (manual entries)
  // ===========================================================
  static Future<List<Map<String, dynamic>>> loadExpenses() async {
    final uid = _cloudMode ? FirebaseAuth.instance.currentUser!.uid : null;
    final now = DateTime.now();
    if (_cache != null &&
        _cacheUid == uid &&
        _cacheAt != null &&
        now.difference(_cacheAt!) < const Duration(seconds: 20)) {
      return List<Map<String, dynamic>>.from(_cache!);
    }

    if (_cloudMode) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('expenses')
            .orderBy('createdAt', descending: true)
            .get(const GetOptions(source: Source.serverAndCache));
        final items = snap.docs
            .map((d) => Expense.fromMap(d.data(), id: d.id))
            .toList();
        _cache = items.map((e) => e.toLegacyMap()).toList();
        _cacheAt = now;
        _cacheUid = uid;
        try {
          await _mirrorToLegacy(items);
        } catch (_) {}
        return List<Map<String, dynamic>>.from(_cache!);
      } catch (_) {
        // Fall back to local mirror if offline/unavailable.
      }
    }
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final local = _decodeLegacy(prefs.getString(_key(phone)));
    _cache = local;
    _cacheAt = now;
    _cacheUid = uid;
    return List<Map<String, dynamic>>.from(local);
  }

  static Future<List<Expense>> loadExpenseModels() async {
    final list = await loadExpenses();
    return list.map((e) => Expense.fromMap(e, id: e['id']?.toString())).toList();
  }

  /// Live stream for the logged-in user's expenses (Firestore). Falls back to
  /// a one-shot stream from local data when cloud is unavailable.
  static Stream<List<Expense>> watchExpenses() {
    if (_cloudMode) return _repo.watchExpenses();
    return Stream.fromFuture(loadExpenseModels());
  }

  static Future<bool> hasDuplicateTitle(String title, {String? excludeId}) async {
    if (_cloudMode) return _repo.existsWithTitle(title, excludeId: excludeId);
    final list = await loadExpenses();
    final key = title.trim().toLowerCase();
    return list.any((e) {
      final id = (e['id'] ?? '').toString();
      if (excludeId != null && id == excludeId) return false;
      final existing = (e['title'] ?? e['note'] ?? '').toString().trim().toLowerCase();
      return existing == key;
    });
  }

  static Future<void> addExpense({
    required double amount,
    required String category,
    required String fieldName,
    required String date,
    required String paidBy,
    required String note,
    String title = '',
  }) async {
    final cleanTitle = title.trim().isEmpty ? note.trim() : title.trim();
    final expense = Expense(
      id: '',
      title: cleanTitle,
      amount: amount,
      category: category,
      fieldName: fieldName,
      date: date,
      paidBy: paidBy,
      note: note.trim(),
      isPaid: paidBy != 'Credit',
    );

    if (_cloudMode) {
      await _repo.addExpense(expense);
      _invalidateCache();
      try {
        await loadExpenses();
      } catch (_) {}
      return;
    }

    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    final key = _key(phone);
    final list = _decodeLegacy(prefs.getString(key));
    list.add({
      ...expense.toLegacyMap(),
      'id': DateTime.now().millisecondsSinceEpoch.toString(),
      'createdAt': DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });
    await _saveLegacy(prefs, key, list);
    _invalidateCache();
  }

  static Future<void> updateExpense({
    required String id,
    required double amount,
    required String category,
    required String fieldName,
    required String date,
    required String paidBy,
    required String note,
    required String title,
  }) async {
    final expense = Expense(
      id: id,
      title: title.trim(),
      amount: amount,
      category: category,
      fieldName: fieldName,
      date: date,
      paidBy: paidBy,
      note: note.trim(),
      isPaid: paidBy != 'Credit',
    );

    if (_cloudMode) {
      await _repo.updateExpense(expense);
      _invalidateCache();
      try {
        await loadExpenses();
      } catch (_) {}
      return;
    }

    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    final key = _key(phone);
    final list = _decodeLegacy(prefs.getString(key));
    final idx = list.indexWhere((e) => (e['id'] ?? '').toString() == id);
    if (idx == -1) return;
    final created = list[idx]['createdAt'];
    list[idx] = {
      ...expense.toLegacyMap(),
      'id': id,
      'createdAt': created ?? DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    };
    await _saveLegacy(prefs, key, list);
    _invalidateCache();
  }

  static Future<void> deleteExpense(String id) async {
    if (_cloudMode) {
      await _repo.deleteExpense(id);
      final phone = await UserStore.getLoggedInPhone();
      if (phone != null) {
        final prefs = await CloudStore.getInstance();
        final key = _key(phone);
        final list = _decodeLegacy(prefs.getString(key));
        list.removeWhere((e) => (e['id'] ?? '').toString() == id);
        await _saveLegacy(prefs, key, list);
      }
      _invalidateCache();
      return;
    }
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    final key = _key(phone);
    final list = _decodeLegacy(prefs.getString(key));
    list.removeWhere((e) => (e['id'] ?? '').toString() == id);
    await _saveLegacy(prefs, key, list);
    _invalidateCache();
  }

  // ===========================================================
  // TOTAL EXPENSE = manual (non-dedicated) + sowing + fertilizer
  //                 + irrigation + harvest labour + hired labour
  //                 + credit payables + machinery fuel
  //                 + pest treatments + land-lease rent
  // ===========================================================
  static Future<double> totalExpense() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return 0;
    final prefs = await CloudStore.getInstance();

    final results = await Future.wait<Object?>([
      loadExpenses(),
      LabourStore.totalCost(),
      CreditStore.totalPayable(),
      MachineryStore.totalFuelCost(),
      PestStore.totalCost(),
      LeaseStore.totalPayable(),
    ]);
    final manual = (results[0] as List).cast<Map<String, dynamic>>();
    double total = 0;
    for (final e in manual) {
      total += ((e['amount'] ?? 0) as num).toDouble();
    }
    total += _sumRecords(prefs.getString('sowing_$phone'), 'cost');
    total += _sumRecords(prefs.getString('fertilizer_$phone'), 'cost');
    total += _sumRecords(prefs.getString('irrigation_$phone'), 'cost');
    total += _sumRecords(prefs.getString('harvests_$phone'), 'labourCost');
    total += results[1] as double;
    total += results[2] as double;
    total += results[3] as double;
    total += results[4] as double;
    total += results[5] as double;
    return total;
  }

  static Future<double> manualExpenseTotal() async {
    final list = await loadExpenses();
    double total = 0;
    for (final e in list) {
      total += ((e['amount'] ?? 0) as num).toDouble();
    }
    return total;
  }

  // ===========================================================
  // TOTAL INCOME
  // ===========================================================
  static Future<double> totalIncome() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return 0;
    final prefs = await CloudStore.getInstance();

    double total = 0;
    final raw = prefs.getString('sales_$phone');
    if (raw != null) {
      for (final s in jsonDecode(raw) as List) {
        final net = ((s['netAmount'] ?? s['amount'] ?? 0) as num).toDouble();
        final status = (s['status'] ?? 'Paid').toString();
        if (_realizedStatuses.contains(status)) {
          total += net;
        } else {
          final received = ((s['receivedAmount'] ?? 0) as num).toDouble();
          total += received.clamp(0, net).toDouble();
        }
      }
    }

    total += await CreditStore.totalReceived();
    return total;
  }

  static Future<double> receivableIncome() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return 0;
    final prefs = await CloudStore.getInstance();

    final raw = prefs.getString('sales_$phone');
    if (raw == null) return 0;

    double total = 0;
    for (final s in jsonDecode(raw) as List) {
      final status = (s['status'] ?? 'Paid').toString();
      if (_realizedStatuses.contains(status)) continue;
      final net = ((s['netAmount'] ?? s['amount'] ?? 0) as num).toDouble();
      final received = ((s['receivedAmount'] ?? 0) as num).toDouble();
      total += (net - received).clamp(0, net).toDouble();
    }
    return total;
  }

  static Future<double> seasonProfit() async {
    return (await totalIncome()) - (await totalExpense());
  }

  static Future<Map<String, double>> byCategory() async {
    final list = await loadExpenses();
    final map = <String, double>{};
    for (final e in list) {
      final cat = (e['category'] ?? 'Other').toString();
      map[cat] = (map[cat] ?? 0) + ((e['amount'] ?? 0) as num).toDouble();
    }
    return map;
  }
}
