import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/expense_store.dart';

const _phone = '3001234567';

void _resetCache() {
  ExpenseStore.resetCache();
}

/// Seeds SharedPreferences with a logged-in user and optional records.
void _seed({
  List<Map<String, dynamic>>? expenses,
  List<Map<String, dynamic>>? sowing,
  List<Map<String, dynamic>>? fertilizer,
  List<Map<String, dynamic>>? irrigation,
  List<Map<String, dynamic>>? harvests,
  List<Map<String, dynamic>>? sales,
}) {
  _resetCache();
  SharedPreferences.setMockInitialValues({
    'logged_in_phone': _phone,
    if (expenses != null) 'expenses_$_phone': jsonEncode(expenses),
    if (sowing != null) 'sowing_$_phone': jsonEncode(sowing),
    if (fertilizer != null) 'fertilizer_$_phone': jsonEncode(fertilizer),
    if (irrigation != null) 'irrigation_$_phone': jsonEncode(irrigation),
    if (harvests != null) 'harvests_$_phone': jsonEncode(harvests),
    if (sales != null) 'sales_$_phone': jsonEncode(sales),
  });
}

void main() {
  group('totalExpense — every cost counted once', () {
    test('combines manual + sowing + fertilizer + irrigation + harvest labour',
        () async {
      _seed(
        expenses: [
          {'amount': 1000, 'category': 'Labour'},
        ],
        sowing: [
          {'cost': 5000},
        ],
        fertilizer: [
          {'cost': 2000},
        ],
        irrigation: [
          {'cost': 500},
        ],
        harvests: [
          {'labourCost': 1500},
        ],
      );

      expect(await ExpenseStore.totalExpense(), 10000);
    });

    test('counts manual expenses in every category', () async {
      _seed(
        expenses: [
          {'amount': 7000, 'category': 'Seeds'},
          {'amount': 3000, 'category': 'Fertilizer'},
          {'amount': 400, 'category': 'Water'},
          {'amount': 600, 'category': 'Labour'},
        ],
      );

      // Seeds/Fertilizer/Water are offered on Add Expense, so a cost typed
      // there must count: 7000 + 3000 + 400 + 600 = 11000.
      expect(await ExpenseStore.totalExpense(), 11000);
    });

    test('manualExpenseTotal still reports all manual entries', () async {
      _seed(expenses: [
        {'amount': 7000, 'category': 'Seeds'},
        {'amount': 600, 'category': 'Labour'},
      ]);

      expect(await ExpenseStore.manualExpenseTotal(), 7600);
    });
  });

  group('income — only Paid sales are realized', () {
    test('totalIncome excludes Pending and Partial', () async {
      _seed(sales: [
        {'netAmount': 10000, 'status': 'Paid'},
        {'netAmount': 5000, 'status': 'Pending'},
        {'netAmount': 2000, 'status': 'Partial'},
      ]);

      expect(await ExpenseStore.totalIncome(), 10000);
      expect(await ExpenseStore.receivableIncome(), 7000);
    });

    test('legacy sale without status is treated as realized', () async {
      _seed(sales: [
        {'netAmount': 3000},
      ]);

      expect(await ExpenseStore.totalIncome(), 3000);
    });
  });

  group('seasonProfit', () {
    test('equals realized income minus total cost', () async {
      _seed(
        expenses: [
          {'amount': 1000, 'category': 'Labour'},
        ],
        harvests: [
          {'labourCost': 500},
        ],
        sales: [
          {'netAmount': 10000, 'status': 'Paid'},
          {'netAmount': 4000, 'status': 'Pending'},
        ],
      );

      // income 10000 - cost 1500 = 8500 (pending 4000 excluded)
      expect(await ExpenseStore.seasonProfit(), 8500);
    });
  });

  test('no logged-in user returns zero everywhere', () async {
    _resetCache();
    SharedPreferences.setMockInitialValues({});

    expect(await ExpenseStore.totalExpense(), 0);
    expect(await ExpenseStore.totalIncome(), 0);
    expect(await ExpenseStore.seasonProfit(), 0);
  });
}
