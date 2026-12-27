import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/analytics_store.dart';
import 'package:cropbook/core/utils/units.dart';
import 'package:cropbook/core/utils/budget_store.dart';

const _phone = '3001234567';

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _date(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')} ${_monthNames[d.month - 1]} ${d.year}';

void _seed({
  bool loggedIn = true,
  List<Map<String, dynamic>>? fields,
  List<Map<String, dynamic>>? sowing,
  List<Map<String, dynamic>>? fertilizer,
  List<Map<String, dynamic>>? irrigation,
  List<Map<String, dynamic>>? harvests,
  List<Map<String, dynamic>>? sales,
  Map<String, Object>? extra,
}) {
  SharedPreferences.setMockInitialValues({
    if (loggedIn) 'logged_in_phone': _phone,
    if (fields != null) 'fields_$_phone': jsonEncode(fields),
    if (sowing != null) 'sowing_$_phone': jsonEncode(sowing),
    if (fertilizer != null) 'fertilizer_$_phone': jsonEncode(fertilizer),
    if (irrigation != null) 'irrigation_$_phone': jsonEncode(irrigation),
    if (harvests != null) 'harvests_$_phone': jsonEncode(harvests),
    if (sales != null) 'sales_$_phone': jsonEncode(sales),
    ...?extra,
  });
}

void main() {
  group('Units', () {
    test('kanal and hectare convert to acres', () {
      expect(Units.toAcres(8, 'Kanal'), 1.0);
      expect(Units.toAcres(1, 'Kanal'), 0.125);
      expect(Units.toAcres(1, 'Hectare'), closeTo(2.47105, 0.0001));
      expect(Units.toAcres(3, 'Acres'), 3.0);
    });

    test('acres convert back to kanal', () {
      expect(Units.fromAcres(8, 'Kanal'), 64.0);
      expect(Units.fromAcres(1, 'Acre'), 1.0);
    });

    test('yield units convert to maund (1 maund = 40 kg)', () {
      expect(Units.yieldToMaund(80, 'kg'), 2.0);
      expect(Units.yieldToMaund(1, 'ton'), 25.0);
      expect(Units.yieldToMaund(5, 'Maund'), 5.0);
    });

    test('unknown unit falls back to acres', () {
      expect(Units.toAcres(2, 'bigha-unknown'), 2.0);
    });
  });

  group('AnalyticsStore.parseDate', () {
    test('parses the app date format', () {
      final d = AnalyticsStore.parseDate('05 Mar 2025');
      expect(d, DateTime(2025, 3, 5));
    });

    test('returns null for unknown formats', () {
      expect(AnalyticsStore.parseDate('2025-03-05'), isNull);
      expect(AnalyticsStore.parseDate(''), isNull);
      expect(AnalyticsStore.parseDate(123), isNull);
    });
  });

  group('profitByCrop', () {
    test('groups income and cost by the crop on the field', () async {
      _seed(
        fields: [
          {'id': 'f1', 'name': 'North', 'crop': 'Wheat', 'area': 5, 'unit': 'Acres'},
          {'id': 'f2', 'name': 'South', 'crop': 'Cotton', 'area': 4, 'unit': 'Kanal'},
        ],
        sowing: [
          {'fieldId': 'f1', 'cost': 20000, 'date': '01 Jan 2026'},
          {'fieldId': 'f2', 'cost': 6000, 'date': '01 Jan 2026'},
        ],
        harvests: [
          {'fieldId': 'f1', 'labourCost': 4000, 'date': '01 Feb 2026'},
        ],
        sales: [
          {'fieldName': 'North', 'netAmount': 60000, 'status': 'Paid', 'date': '01 Mar 2026'},
          {'fieldName': 'North', 'netAmount': 5000, 'status': 'Pending', 'date': '01 Mar 2026'},
        ],
      );

      final byCrop = await AnalyticsStore.profitByCrop();
      final wheat = byCrop.firstWhere((c) => c.crop == 'Wheat');
      final cotton = byCrop.firstWhere((c) => c.crop == 'Cotton');

      expect(wheat.cost, 24000); // 20000 sowing + 4000 harvest labour
      expect(wheat.income, 60000); // pending excluded
      expect(wheat.profit, 36000);
      expect(cotton.cost, 6000);
      expect(cotton.income, 0);
    });
  });

  group('cropAnalytics', () {
    test('computes per-acre numbers using converted area', () async {
      _seed(
        fields: [
          // 8 kanal = 1 acre
          {'id': 'f1', 'name': 'North', 'crop': 'Wheat', 'area': 8, 'unit': 'Kanal'},
        ],
        sowing: [
          {'fieldId': 'f1', 'cost': 10000, 'date': '01 Jan 2026'},
        ],
        harvests: [
          {
            'fieldId': 'f1',
            'labourCost': 2000,
            'totalYield': 160, // kg
            'unit': 'kg',
            'date': '01 Feb 2026',
          },
        ],
        sales: [
          {'fieldName': 'North', 'netAmount': 30000, 'status': 'Paid', 'date': '01 Mar 2026'},
        ],
      );

      final s = await AnalyticsStore.cropAnalytics('Wheat');
      expect(s.areaAcres, 1.0);
      expect(s.cost, 12000);
      expect(s.income, 30000);
      expect(s.yieldMaund, 4.0); // 160 kg / 40
      expect(s.yieldPerAcre, 4.0);
      expect(s.costPerAcre, 12000);
      expect(s.incomePerAcre, 30000);
      expect(s.profitPerAcre, 18000);
    });
  });

  group('monthlyTotals', () {
    test('places a paid sale in the current month bucket', () async {
      final today = _date(DateTime.now());
      _seed(
        sales: [
          {'netAmount': 7000, 'status': 'Paid', 'date': today},
        ],
      );

      final months = await AnalyticsStore.monthlyTotals(months: 6);
      expect(months.length, 6);
      expect(months.last.income, 7000);
    });
  });

  group('BudgetStore.effectiveBudget', () {
    test('per-unit budget multiplies by land converted to the unit', () async {
      _seed(extra: {
        'budget_mode_$_phone': 'per_unit',
        'budget_unit_$_phone': 'Kanal',
        'budget_per_unit_$_phone': 100.0,
      });

      // 8 acres = 64 kanal; 64 × 100 = 6400
      expect(await BudgetStore.effectiveBudget(8), 6400);
    });

    test('total-mode budget is returned as-is', () async {
      _seed(extra: {
        'budget_mode_$_phone': 'total',
        'budget_$_phone': 250000.0,
      });

      expect(await BudgetStore.effectiveBudget(8), 250000);
    });
  });
}
