import 'expense_store.dart';
import 'field_store.dart';
import 'record_store.dart';
import 'sale_store.dart';
import 'labour_store.dart';
import 'credit_store.dart';
import 'units.dart';

/// Real-data analytics computed from the user's stored records.
/// Nothing here is hardcoded — every number comes from what the farmer entered.
class CropProfit {
  final String crop;
  final double income;
  final double cost;
  const CropProfit(this.crop, this.income, this.cost);
  double get profit => income - cost;
}

class CropAnalytics {
  final String crop;
  final double areaAcres;
  final double yieldMaund;
  final double cost;
  final double income;
  const CropAnalytics({
    required this.crop,
    required this.areaAcres,
    required this.yieldMaund,
    required this.cost,
    required this.income,
  });

  bool get hasData => areaAcres > 0 || yieldMaund > 0 || cost > 0 || income > 0;
  double get yieldPerAcre => areaAcres > 0 ? yieldMaund / areaAcres : 0;
  double get costPerAcre => areaAcres > 0 ? cost / areaAcres : 0;
  double get incomePerAcre => areaAcres > 0 ? income / areaAcres : 0;
  double get profitPerAcre => incomePerAcre - costPerAcre;
}

class MonthTotals {
  final String label;
  final double income;
  final double expense;
  const MonthTotals(this.label, this.income, this.expense);
}

/// A complete income/expense snapshot for a date range (used by Reports).
///
/// [from] and [to] are both null for the "Season" view, which matches the
/// exact season-to-date figures shown elsewhere in the app.
class PeriodReport {
  final double income;
  final double expense;
  final List<MonthTotals> months;
  final List<CropProfit> byCrop;

  const PeriodReport({
    required this.income,
    required this.expense,
    required this.months,
    required this.byCrop,
  });

  double get profit => income - expense;
}

class AnalyticsStore {
  static const List<String> _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static double _num(dynamic v) => (v as num?)?.toDouble() ?? 0;

  /// The part of a sale that counts as realized income right now:
  /// the full net amount when 'Paid', otherwise whatever has been received.
  static double _realizedSale(Map<String, dynamic> s) {
    final net = _num(s['netAmount'] ?? s['amount']);
    final status = (s['status'] ?? 'Paid').toString();
    if (status == 'Paid') return net;
    final received = _num(s['receivedAmount']);
    return received > net ? net : received;
  }

  /// Parses the app's date strings ("01 Jan 2026"). Returns null if unknown.
  static DateTime? parseDate(dynamic raw) {
    if (raw is! String) return null;
    final parts = raw.trim().split(RegExp(r'\s+'));
    if (parts.length != 3) return null;
    final day = int.tryParse(parts[0]);
    final month = _monthNames.indexOf(parts[1]) + 1;
    final year = int.tryParse(parts[2]);
    if (day == null || month == 0 || year == null) return null;
    return DateTime(year, month, day);
  }

  /// Profit per crop: realized (Paid) sale income minus all recorded costs,
  /// grouped by the crop grown on the field the record belongs to.
  static Future<List<CropProfit>> profitByCrop() async {
    final fields = await FieldStore.loadFields();
    final cropById = <String, String>{};
    final cropByName = <String, String>{};
    for (final f in fields) {
      final crop = (f['crop'] ?? 'Other').toString();
      cropById[(f['id'] ?? '').toString()] = crop;
      cropByName[(f['name'] ?? '').toString()] = crop;
    }

    final income = <String, double>{};
    final cost = <String, double>{};

    void addCost(String? crop, double amount) {
      if (amount == 0) return;
      final key = (crop == null || crop.isEmpty) ? 'Other' : crop;
      cost[key] = (cost[key] ?? 0) + amount;
    }

    String cropForRecord(Map<String, dynamic> r) {
      final explicit = (r['crop'] ?? '').toString();
      if (explicit.isNotEmpty) return explicit;
      return cropById[(r['fieldId'] ?? '').toString()] ?? 'Other';
    }

    for (final r in await RecordStore.loadSowing()) {
      addCost(cropForRecord(r), _num(r['cost']));
    }
    for (final r in await RecordStore.loadFertilizer()) {
      addCost(cropForRecord(r), _num(r['cost']));
    }
    for (final r in await RecordStore.loadIrrigation()) {
      addCost(cropForRecord(r), _num(r['cost']));
    }
    for (final r in await SaleStore.loadHarvests()) {
      addCost(cropForRecord(r), _num(r['labourCost']));
    }
    for (final l in await LabourStore.load()) {
      addCost(cropByName[l.fieldName], l.amount);
    }
    for (final c in await CreditStore.load()) {
      if (!c.isPayable) continue;
      addCost(cropByName[c.fieldName], c.amount);
    }
    for (final e in await ExpenseStore.loadExpenses()) {
      addCost(cropByName[(e['fieldName'] ?? '').toString()], _num(e['amount']));
    }
    for (final s in await SaleStore.loadSales()) {
      final amt = _realizedSale(s);
      if (amt == 0) continue;
      final key = cropByName[(s['fieldName'] ?? '').toString()] ?? 'Other';
      income[key] = (income[key] ?? 0) + amt;
    }

    final crops = {...income.keys, ...cost.keys};
    final result = crops
        .map((c) => CropProfit(c, income[c] ?? 0, cost[c] ?? 0))
        .toList();
    result.sort((a, b) => b.profit.compareTo(a.profit));
    return result;
  }

  /// Income and expense for the last [months] months (oldest first).
  static Future<List<MonthTotals>> monthlyTotals({int months = 6}) async {
    final now = DateTime.now();
    final buckets = <int, List<double>>{}; // year*100+month -> [income, expense]
    final order = <int>[];

    for (int i = months - 1; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      final key = d.year * 100 + d.month;
      buckets[key] = [0, 0];
      order.add(key);
    }

    void addAt(dynamic dateStr, double income, double expense) {
      final d = parseDate(dateStr);
      if (d == null) return;
      final key = d.year * 100 + d.month;
      final b = buckets[key];
      if (b == null) return;
      b[0] += income;
      b[1] += expense;
    }

    final results = await Future.wait<Object?>([
      RecordStore.loadSowing(),
      RecordStore.loadFertilizer(),
      RecordStore.loadIrrigation(),
      SaleStore.loadHarvests(),
      LabourStore.load(),
      CreditStore.load(),
      ExpenseStore.loadExpenses(),
      SaleStore.loadSales(),
    ]);
    final sowing = (results[0] as List).cast<Map<String, dynamic>>();
    final fertilizer = (results[1] as List).cast<Map<String, dynamic>>();
    final irrigation = (results[2] as List).cast<Map<String, dynamic>>();
    final harvests = (results[3] as List).cast<Map<String, dynamic>>();
    final labour = (results[4] as List);
    final credits = (results[5] as List);
    final expenses = (results[6] as List).cast<Map<String, dynamic>>();
    final sales = (results[7] as List).cast<Map<String, dynamic>>();

    for (final r in sowing) { addAt(r['date'], 0, _num(r['cost'])); }
    for (final r in fertilizer) { addAt(r['date'], 0, _num(r['cost'])); }
    for (final r in irrigation) { addAt(r['date'], 0, _num(r['cost'])); }
    for (final r in harvests) { addAt(r['date'], 0, _num(r['labourCost'])); }
    for (final l in labour) { final v=l as dynamic; addAt(v.date, 0, (v.amount as num).toDouble()); }
    for (final c in credits) {
      final v=c as dynamic;
      if (v.isPayable as bool) { addAt(v.date, 0, (v.amount as num).toDouble()); }
      else { addAt(v.date, (v.paid as num).toDouble(), 0); }
    }
    for (final e in expenses) { addAt(e['date'], 0, _num(e['amount'])); }
    for (final s in sales) {
      final amt = _realizedSale(s);
      if (amt == 0) continue;
      addAt(s['date'], amt, 0);
    }

    return order.map((key) {
      final b = buckets[key]!;
      return MonthTotals(_monthNames[key % 100 - 1], b[0], b[1]);
    }).toList();
  }

  /// A complete income/expense snapshot for a date range.
  ///
  /// With [from] and [to] both null this is the "Season to date" view and it
  /// returns exactly the app-wide totals (so the header always agrees with the
  /// rest of the app). Otherwise only records whose date falls inside the
  /// range are counted.
  static Future<PeriodReport> periodReport({
    DateTime? from,
    DateTime? to,
  }) async {
    if (from == null && to == null) {
      return PeriodReport(
        income: await ExpenseStore.totalIncome(),
        expense: await ExpenseStore.totalExpense(),
        months: await monthlyTotals(months: 6),
        byCrop: await profitByCrop(),
      );
    }

    final start = from == null ? null : DateTime(from.year, from.month, from.day);
    final end = to == null ? null : DateTime(to.year, to.month, to.day);

    bool inRange(dynamic raw) {
      final d = parseDate(raw);
      if (d == null) return false;
      if (start != null && d.isBefore(start)) return false;
      if (end != null && d.isAfter(end)) return false;
      return true;
    }

    final fields = await FieldStore.loadFields();
    final cropById = <String, String>{};
    final cropByName = <String, String>{};
    for (final f in fields) {
      final crop = (f['crop'] ?? 'Other').toString();
      cropById[(f['id'] ?? '').toString()] = crop;
      cropByName[(f['name'] ?? '').toString()] = crop;
    }

    double income = 0;
    double expense = 0;
    final cropIncome = <String, double>{};
    final cropCost = <String, double>{};

    void addIncome(String? crop, double amount) {
      if (amount == 0) return;
      income += amount;
      final key = (crop == null || crop.isEmpty) ? 'Other' : crop;
      cropIncome[key] = (cropIncome[key] ?? 0) + amount;
    }

    void addExpense(String? crop, double amount) {
      if (amount == 0) return;
      expense += amount;
      final key = (crop == null || crop.isEmpty) ? 'Other' : crop;
      cropCost[key] = (cropCost[key] ?? 0) + amount;
    }

    String cropForRecord(Map<String, dynamic> r) {
      final explicit = (r['crop'] ?? '').toString();
      if (explicit.isNotEmpty) return explicit;
      return cropById[(r['fieldId'] ?? '').toString()] ?? 'Other';
    }

    for (final r in await RecordStore.loadSowing()) {
      if (inRange(r['date'])) addExpense(cropForRecord(r), _num(r['cost']));
    }
    for (final r in await RecordStore.loadFertilizer()) {
      if (inRange(r['date'])) addExpense(cropForRecord(r), _num(r['cost']));
    }
    for (final r in await RecordStore.loadIrrigation()) {
      if (inRange(r['date'])) addExpense(cropForRecord(r), _num(r['cost']));
    }
    for (final r in await SaleStore.loadHarvests()) {
      if (inRange(r['date'])) addExpense(cropForRecord(r), _num(r['labourCost']));
    }
    for (final l in await LabourStore.load()) {
      if (inRange(l.date)) addExpense(cropByName[l.fieldName], l.amount);
    }
    for (final c in await CreditStore.load()) {
      if (!inRange(c.date)) continue;
      if (c.isPayable) {
        // Money the farmer owes is a cost taken on in this period.
        addExpense(cropByName[c.fieldName], c.amount);
      } else {
        // Only the part actually received counts as income (matches
        // ExpenseStore.totalIncome and monthlyTotals).
        addIncome(cropByName[c.fieldName], c.paid);
      }
    }
    for (final e in await ExpenseStore.loadExpenses()) {
      if (inRange(e['date'])) {
        addExpense(cropByName[(e['fieldName'] ?? '').toString()], _num(e['amount']));
      }
    }
    for (final s in await SaleStore.loadSales()) {
      final amt = _realizedSale(s);
      if (amt == 0 || !inRange(s['date'])) continue;
      addIncome(cropByName[(s['fieldName'] ?? '').toString()], amt);
    }

    // Monthly buckets spanning the range (or the months the data covers).
    final monthKeys = <int>{};
    void addMonth(dynamic raw) {
      final d = parseDate(raw);
      if (d == null) return;
      monthKeys.add(d.year * 100 + d.month);
    }

    if (start != null && end != null) {
      var d = DateTime(start.year, start.month, 1);
      final last = DateTime(end.year, end.month, 1);
      var guard = 0;
      while (!d.isAfter(last) && guard < 240) {
        monthKeys.add(d.year * 100 + d.month);
        d = DateTime(d.year, d.month + 1, 1);
        guard++;
      }
    } else {
      for (final r in await RecordStore.loadSowing()) {
        if (inRange(r['date'])) addMonth(r['date']);
      }
      for (final r in await RecordStore.loadFertilizer()) {
        if (inRange(r['date'])) addMonth(r['date']);
      }
      for (final r in await RecordStore.loadIrrigation()) {
        if (inRange(r['date'])) addMonth(r['date']);
      }
      for (final r in await SaleStore.loadHarvests()) {
        if (inRange(r['date'])) addMonth(r['date']);
      }
      for (final l in await LabourStore.load()) {
        if (inRange(l.date)) addMonth(l.date);
      }
      for (final c in await CreditStore.load()) {
        if (inRange(c.date)) addMonth(c.date);
      }
      for (final e in await ExpenseStore.loadExpenses()) {
        if (inRange(e['date'])) addMonth(e['date']);
      }
      for (final s in await SaleStore.loadSales()) {
        if (inRange(s['date'])) addMonth(s['date']);
      }
    }

    final months = monthKeys.toList()..sort();
    final trimmed = months.length > 24 ? months.sublist(months.length - 24) : months;

    final bucket = <int, List<double>>{
      for (final k in trimmed) k: [0, 0],
    };

    void addAt(dynamic dateStr, double inc, double exp) {
      final d = parseDate(dateStr);
      if (d == null) return;
      final b = bucket[d.year * 100 + d.month];
      if (b == null) return;
      b[0] += inc;
      b[1] += exp;
    }

    // Re-walk the same sources to fill the month buckets.
    for (final r in await RecordStore.loadSowing()) {
      if (inRange(r['date'])) addAt(r['date'], 0, _num(r['cost']));
    }
    for (final r in await RecordStore.loadFertilizer()) {
      if (inRange(r['date'])) addAt(r['date'], 0, _num(r['cost']));
    }
    for (final r in await RecordStore.loadIrrigation()) {
      if (inRange(r['date'])) addAt(r['date'], 0, _num(r['cost']));
    }
    for (final r in await SaleStore.loadHarvests()) {
      if (inRange(r['date'])) addAt(r['date'], 0, _num(r['labourCost']));
    }
    for (final l in await LabourStore.load()) {
      if (inRange(l.date)) addAt(l.date, 0, l.amount);
    }
    for (final c in await CreditStore.load()) {
      if (!inRange(c.date)) continue;
      if (c.isPayable) {
        addAt(c.date, 0, c.amount);
      } else {
        addAt(c.date, c.paid, 0);
      }
    }
    for (final e in await ExpenseStore.loadExpenses()) {
      if (inRange(e['date'])) addAt(e['date'], 0, _num(e['amount']));
    }
    for (final s in await SaleStore.loadSales()) {
      final amt = _realizedSale(s);
      if (amt == 0 || !inRange(s['date'])) continue;
      addAt(s['date'], amt, 0);
    }

    final cropKeys = {...cropIncome.keys, ...cropCost.keys};
    final byCrop = cropKeys
        .map((c) => CropProfit(c, cropIncome[c] ?? 0, cropCost[c] ?? 0))
        .toList()
      ..sort((a, b) => b.profit.compareTo(a.profit));

    return PeriodReport(
      income: income,
      expense: expense,
      months: trimmed
          .map((k) => MonthTotals(_monthNames[k % 100 - 1], bucket[k]![0], bucket[k]![1]))
          .toList(),
      byCrop: byCrop,
    );
  }

  /// Real analytics for one crop, derived from fields, harvests, records and
  /// paid sales.
  static Future<CropAnalytics> cropAnalytics(String crop) async {
    final fields = await FieldStore.loadFields();
    final match = fields.where((f) => (f['crop'] ?? '') == crop).toList();
    final ids = match.map((f) => (f['id'] ?? '').toString()).toSet();
    final names = match.map((f) => (f['name'] ?? '').toString()).toSet();

    double areaAcres = 0;
    for (final f in match) {
      areaAcres +=
          Units.toAcres(_num(f['area']), (f['unit'] ?? 'Acres').toString());
    }

    double yieldMaund = 0;
    double cost = 0;

    for (final r in await RecordStore.loadSowing()) {
      if (ids.contains((r['fieldId'] ?? '').toString())) {
        cost += _num(r['cost']);
      }
    }
    for (final r in await RecordStore.loadFertilizer()) {
      if (ids.contains((r['fieldId'] ?? '').toString())) {
        cost += _num(r['cost']);
      }
    }
    for (final r in await RecordStore.loadIrrigation()) {
      if (ids.contains((r['fieldId'] ?? '').toString())) {
        cost += _num(r['cost']);
      }
    }
    for (final r in await SaleStore.loadHarvests()) {
      if (ids.contains((r['fieldId'] ?? '').toString())) {
        cost += _num(r['labourCost']);
        yieldMaund +=
            Units.yieldToMaund(_num(r['totalYield']), (r['unit'] ?? 'Maund').toString());
      }
    }
    for (final l in await LabourStore.load()) {
      if (names.contains(l.fieldName)) {
        cost += l.amount;
      }
    }
    for (final c in await CreditStore.load()) {
      if (!c.isPayable) continue;
      if (names.contains(c.fieldName)) {
        cost += c.amount;
      }
    }
    for (final e in await ExpenseStore.loadExpenses()) {
      if (names.contains((e['fieldName'] ?? '').toString())) {
        cost += _num(e['amount']);
      }
    }

    double income = 0;
    for (final s in await SaleStore.loadSales()) {
      if (!names.contains((s['fieldName'] ?? '').toString())) continue;
      income += _realizedSale(s);
    }

    return CropAnalytics(
      crop: crop,
      areaAcres: areaAcres,
      yieldMaund: yieldMaund,
      cost: cost,
      income: income,
    );
  }

  /// Yield per acre (maund) for a crop grouped by year, oldest first.
  static Future<Map<int, double>> yearlyYield(String crop) async {
    final fields = await FieldStore.loadFields();
    final match = fields.where((f) => (f['crop'] ?? '') == crop).toList();
    final ids = match.map((f) => (f['id'] ?? '').toString()).toSet();

    double areaAcres = 0;
    for (final f in match) {
      areaAcres +=
          Units.toAcres(_num(f['area']), (f['unit'] ?? 'Acres').toString());
    }
    if (areaAcres <= 0) return {};

    final byYear = <int, double>{};
    for (final r in await SaleStore.loadHarvests()) {
      if (!ids.contains((r['fieldId'] ?? '').toString())) continue;
      final d = parseDate(r['date']);
      if (d == null) continue;
      byYear[d.year] =
          (byYear[d.year] ?? 0) + Units.yieldToMaund(_num(r['totalYield']), (r['unit'] ?? 'Maund').toString());
    }

    final years = byYear.keys.toList()..sort();
    return {for (final y in years) y: byYear[y]! / areaAcres};
  }
}
