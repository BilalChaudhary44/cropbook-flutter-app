import 'dart:convert';
import '../services/cloud_store.dart';
import 'user_store.dart';
import 'units.dart';

/// Budget is stored per user.
/// Keys:
///   budget_<phone>            → double (total amount)
///   budget_mode_<phone>       → 'total' | 'per_unit'
///   budget_unit_<phone>       → 'Acre' | 'Kanal'
///   budget_per_unit_<phone>   → double
///   category_budgets_<phone>  → JSON map {category: amount}
class BudgetStore {
  /// Spending categories a monthly budget can be set for. These match the
  /// categories used in Add Expense, so the "spent this month" figures line up.
  static const List<String> categories = [
    'Seeds',
    'Fertilizer',
    'Labour',
    'Fuel',
    'Machinery',
    'Water',
    'Spray',
    'Other',
  ];

  static Future<double> loadBudget() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return 0;
    final prefs = await CloudStore.getInstance();
    return prefs.getDouble('budget_$phone') ?? 0;
  }

  static Future<void> saveBudget(double amount) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setDouble('budget_$phone', amount);
  }

  static Future<String> loadMode() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return 'total';
    final prefs = await CloudStore.getInstance();
    return prefs.getString('budget_mode_$phone') ?? 'total';
  }

  static Future<void> saveMode(String mode) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString('budget_mode_$phone', mode);
  }

  static Future<String> loadUnit() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return 'Acre';
    final prefs = await CloudStore.getInstance();
    return prefs.getString('budget_unit_$phone') ?? 'Acre';
  }

  static Future<void> saveUnit(String unit) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setString('budget_unit_$phone', unit);
  }

  static Future<double> loadPerUnit() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return 0;
    final prefs = await CloudStore.getInstance();
    return prefs.getDouble('budget_per_unit_$phone') ?? 0;
  }

  static Future<void> savePerUnit(double amount) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    await prefs.setDouble('budget_per_unit_$phone', amount);
  }

  /// Effective budget:
  ///   - mode 'total' → return saved budget
  ///   - mode 'per_unit' → perUnit × land expressed in the chosen unit
  ///
  /// [userLandAcres] is always in acres, so it is converted to the budget's
  /// unit (e.g. kanal) before multiplying.
  static Future<double> effectiveBudget(double userLandAcres) async {
    final mode = await loadMode();
    if (mode == 'per_unit') {
      final unit = await loadUnit();
      final land = Units.fromAcres(userLandAcres, unit);
      return (await loadPerUnit()) * land;
    }
    return loadBudget();
  }

  // ===========================================================
  // MONTHLY CATEGORY BUDGETS
  // ===========================================================

  static String _categoryKey(String phone) => 'category_budgets_$phone';

  /// Every category budget, as {category: monthly amount}. Only categories with
  /// a positive amount are kept.
  static Future<Map<String, double>> loadCategoryBudgets() async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return {};
    final prefs = await CloudStore.getInstance();
    final raw = prefs.getString(_categoryKey(phone));
    if (raw == null) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) return {};
    final map = <String, double>{};
    decoded.forEach((key, value) {
      final amount = (value as num?)?.toDouble() ?? 0;
      if (amount > 0) map[key.toString()] = amount;
    });
    return map;
  }

  static Future<void> saveCategoryBudgets(Map<String, double> budgets) async {
    final phone = await UserStore.getLoggedInPhone();
    if (phone == null) return;
    final prefs = await CloudStore.getInstance();
    final clean = <String, double>{};
    budgets.forEach((key, value) {
      if (value > 0) clean[key] = value;
    });
    await prefs.setString(_categoryKey(phone), jsonEncode(clean));
  }

  /// Sets one category's monthly budget. An amount of 0 (or less) removes it.
  static Future<void> setCategoryBudget(String category, double amount) async {
    final budgets = await loadCategoryBudgets();
    if (amount > 0) {
      budgets[category] = amount;
    } else {
      budgets.remove(category);
    }
    await saveCategoryBudgets(budgets);
  }

  static Future<void> clearCategoryBudget(String category) async {
    final budgets = await loadCategoryBudgets();
    budgets.remove(category);
    await saveCategoryBudgets(budgets);
  }
}