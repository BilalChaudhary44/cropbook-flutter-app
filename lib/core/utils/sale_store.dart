import 'dart:convert';
import '../services/cloud_store.dart';
import 'date_helpers.dart';
import 'user_store.dart';

/// Harvests and Sales are stored per user.
/// Keys:
///   harvests_<phone> → list of harvest records
///   sales_<phone>    → list of sales records
class SaleStore {
  /// A counter mixed into new ids so two records saved in the same clock tick
  /// never share an id (the Windows clock can repeat within a millisecond).
  static int _seq = 0;

  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  // ===========================================================
  // HARVEST
  // ===========================================================
  static Future<List<Map<String, dynamic>>> loadHarvests() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('harvests_$phone');
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// Harvests sorted newest-first by their real date.
  static Future<List<Map<String, dynamic>>> sortedHarvests() async {
    final list = await loadHarvests();
    list.sort((a, b) {
      final da = DateHelpers.parse(a['date']);
      final db = DateHelpers.parse(b['date']);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
    return list;
  }

  static Future<void> addHarvest({
    required String fieldId,
    required String fieldName,
    required String crop,
    required String date,
    required double moisture,
    required double totalYield,
    required String unit,
    required String storagePlace,
    required double labourCost,
  }) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();

    final raw = prefs.getString('harvests_$phone');
    final list = raw == null
        ? <Map<String, dynamic>>[]
        : (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    list.add({
      'id': _newId(),
      'fieldId': fieldId,
      'fieldName': fieldName,
      'crop': crop,
      'date': date,
      'moisture': moisture,
      'totalYield': totalYield,
      'unit': unit,
      'storagePlace': storagePlace,
      'labourCost': labourCost,
    });

    await prefs.setString('harvests_$phone', jsonEncode(list));
  }

  // ===========================================================
  // SALES
  // ===========================================================
  static Future<List<Map<String, dynamic>>> loadSales() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return [];
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('sales_$phone');
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  /// Sales sorted newest-first by their real date.
  static Future<List<Map<String, dynamic>>> sortedSales() async {
    final list = await loadSales();
    list.sort((a, b) {
      final da = DateHelpers.parse(a['date']);
      final db = DateHelpers.parse(b['date']);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return db.compareTo(da);
    });
    return list;
  }

  /// The amount of a sale that still needs to be received.
  ///
  /// A 'Paid' sale is fully received. For 'Partial'/'Pending' sales the
  /// outstanding is the net amount minus whatever has been received.
  static double outstandingOf(Map<String, dynamic> s) {
    final net = ((s['netAmount'] ?? s['amount'] ?? 0) as num).toDouble();
    final status = (s['status'] ?? 'Paid').toString();
    if (status == 'Paid') return 0;
    final received = ((s['receivedAmount'] ?? 0) as num).toDouble();
    final left = net - received;
    return left < 0 ? 0 : left;
  }

  static Future<void> addSale({
    required String fieldName,
    required String buyer,
    required double quantity,
    required double rate,
    required String date,
    required double commissionPercent,
    required String status, // 'Paid' | 'Partial' | 'Pending'
    required String note,
    double receivedAmount = 0,
  }) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();

    final raw = prefs.getString('sales_$phone');
    final list = raw == null
        ? <Map<String, dynamic>>[]
        : (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final gross = quantity * rate;
    final commission = gross * (commissionPercent / 100);
    final net = gross - commission;

    // 'Paid' means fully received; Pending means nothing yet.
    final received = status == 'Paid' ? net : receivedAmount.clamp(0, net);

    list.add({
      'id': _newId(),
      'fieldName': fieldName,
      'buyer': buyer,
      'quantity': quantity,
      'rate': rate,
      'date': date,
      'commissionPercent': commissionPercent,
      'gross': gross,
      'commission': commission,
      'netAmount': net,
      'receivedAmount': received,
      'status': status,
      'note': note,
    });

    await prefs.setString('sales_$phone', jsonEncode(list));
  }

  /// Records a payment against a sale and keeps its status in step.
  static Future<void> addPayment(String id, double amount) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('sales_$phone');
    if (raw == null) return;

    final list = (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    final index = list.indexWhere((e) => e['id'].toString() == id);
    if (index == -1) return;

    final s = list[index];
    final net = ((s['netAmount'] ?? s['amount'] ?? 0) as num).toDouble();
    final paid = (((s['receivedAmount'] ?? 0) as num).toDouble() + amount)
        .clamp(0, net)
        .toDouble();

    s['receivedAmount'] = paid;
    s['status'] = paid >= net && net > 0 ? 'Paid' : (paid <= 0 ? 'Pending' : 'Partial');
    list[index] = s;

    await prefs.setString('sales_$phone', jsonEncode(list));
  }

  /// Marks a sale fully received.
  static Future<void> markPaid(String id) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('sales_$phone');
    if (raw == null) return;

    final list = (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    final index = list.indexWhere((e) => e['id'].toString() == id);
    if (index == -1) return;
    final s = list[index];
    s['receivedAmount'] = ((s['netAmount'] ?? s['amount'] ?? 0) as num).toDouble();
    s['status'] = 'Paid';
    list[index] = s;
    await prefs.setString('sales_$phone', jsonEncode(list));
  }

  // ===========================================================
  // TOTALS
  // ===========================================================
  static Future<double> totalSales() async {
    final sales = await loadSales();
    double total = 0;
    for (final s in sales) {
      total += ((s['netAmount'] ?? 0) as num).toDouble();
    }
    return total;
  }

  /// Total net amount still to be received across all sales.
  static Future<double> pendingAmount() async {
    final sales = await loadSales();
    double total = 0;
    for (final s in sales) {
      total += outstandingOf(s);
    }
    return total;
  }

  static Future<int> pendingCount() async {
    final sales = await loadSales();
    return sales.where((s) => (s['status'] ?? '') == 'Pending').length;
  }

  // ===========================================================
  // DELETE (by record id)
  // ===========================================================
  static Future<void> deleteSale(String id) async => _deleteById('sales', id);

  static Future<void> deleteHarvest(String id) async =>
      _deleteById('harvests', id);

  static Future<void> _deleteById(String kind, String id) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString('${kind}_$phone');
    if (raw == null) return;

    final list = (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    list.removeWhere((e) => e['id'] == id);
    await prefs.setString('${kind}_$phone', jsonEncode(list));
  }
}