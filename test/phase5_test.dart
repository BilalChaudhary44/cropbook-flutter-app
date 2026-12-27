import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/analytics_store.dart';
import 'package:cropbook/core/utils/expense_store.dart';
import 'package:cropbook/core/utils/sale_store.dart';

const _phone = '3001234567';

void _login() {
  SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
}

String _seedSales(List<Map<String, dynamic>> sales) {
  SharedPreferences.setMockInitialValues({
    'logged_in_phone': _phone,
    'sales_$_phone': jsonEncode(sales),
  });
  return 'sales_$_phone';
}

void main() {
  group('SaleStore — received amounts', () {
    test('a Paid sale is fully received', () async {
      _login();
      await SaleStore.addSale(
        fieldName: 'North',
        buyer: 'Mill',
        quantity: 100,
        rate: 3900,
        date: '05 Mar 2026',
        commissionPercent: 1,
        status: 'Paid',
        note: '',
      );

      final sales = await SaleStore.loadSales();
      expect(sales, hasLength(1));
      expect((sales.first['netAmount'] as num).toDouble(), 386100);
      expect((sales.first['receivedAmount'] as num).toDouble(), 386100);
      expect(SaleStore.outstandingOf(sales.first), 0);
    });

    test('a Partial sale keeps the unpaid remainder outstanding', () async {
      _login();
      await SaleStore.addSale(
        fieldName: 'North',
        buyer: 'Mill',
        quantity: 40,
        rate: 3850,
        date: '05 Mar 2026',
        commissionPercent: 1,
        status: 'Partial',
        note: '',
        receivedAmount: 100000,
      );

      final s = (await SaleStore.loadSales()).first;
      final net = (s['netAmount'] as num).toDouble();
      expect(net, 152460);
      expect((s['receivedAmount'] as num).toDouble(), 100000);
      expect(SaleStore.outstandingOf(s), closeTo(52460, 0.01));
    });

    test('addPayment moves Partial → Paid once fully paid', () async {
      _login();
      await SaleStore.addSale(
        fieldName: 'North',
        buyer: 'Mill',
        quantity: 40,
        rate: 3850,
        date: '05 Mar 2026',
        commissionPercent: 1,
        status: 'Partial',
        note: '',
        receivedAmount: 100000,
      );
      final id = (await SaleStore.loadSales()).first['id'].toString();

      await SaleStore.addPayment(id, 10000);
      var s = (await SaleStore.loadSales()).first;
      expect(s['status'], 'Partial');
      expect((s['receivedAmount'] as num).toDouble(), 110000);

      await SaleStore.addPayment(id, 999999); // overpaid → clamped to net
      s = (await SaleStore.loadSales()).first;
      expect(s['status'], 'Paid');
      expect((s['receivedAmount'] as num).toDouble(), 152460);
      expect(SaleStore.outstandingOf(s), 0);
    });

    test('markPaid settles the sale completely', () async {
      _login();
      await SaleStore.addSale(
        fieldName: 'North',
        buyer: 'Mill',
        quantity: 10,
        rate: 1000,
        date: '05 Mar 2026',
        commissionPercent: 0,
        status: 'Pending',
        note: '',
      );
      final id = (await SaleStore.loadSales()).first['id'].toString();

      await SaleStore.markPaid(id);
      final s = (await SaleStore.loadSales()).first;
      expect(s['status'], 'Paid');
      expect((s['receivedAmount'] as num).toDouble(), 10000);
    });

    test('pendingAmount sums the outstanding of every unpaid sale', () async {
      _seedSales([
        {'netAmount': 10000, 'status': 'Paid', 'receivedAmount': 10000, 'date': '01 Jan 2026'},
        {'netAmount': 5000, 'status': 'Pending', 'receivedAmount': 0, 'date': '01 Jan 2026'},
        {'netAmount': 8000, 'status': 'Partial', 'receivedAmount': 3000, 'date': '01 Jan 2026'},
      ]);

      expect(await SaleStore.pendingAmount(), 5000 + 5000);
    });

    test('sortedSales returns the newest date first', () async {
      _seedSales([
        {'netAmount': 1, 'status': 'Paid', 'date': '01 Jan 2026'},
        {'netAmount': 2, 'status': 'Paid', 'date': '20 Feb 2026'},
        {'netAmount': 3, 'status': 'Paid', 'date': '10 Jan 2026'},
      ]);

      final sorted = await SaleStore.sortedSales();
      expect(sorted.map((s) => s['date']).toList(),
          ['20 Feb 2026', '10 Jan 2026', '01 Jan 2026']);
    });
  });

  group('income model — received part counts', () {
    test('totalIncome adds the received part of a Partial sale', () async {
      _seedSales([
        {'netAmount': 10000, 'status': 'Paid', 'receivedAmount': 10000},
        {'netAmount': 8000, 'status': 'Partial', 'receivedAmount': 3000},
        {'netAmount': 5000, 'status': 'Pending', 'receivedAmount': 0},
      ]);

      expect(await ExpenseStore.totalIncome(), 13000);
      expect(await ExpenseStore.receivableIncome(), 5000 + 5000);
    });

    test('legacy Partial sale without received amount is fully receivable',
        () async {
      _seedSales([
        {'netAmount': 2000, 'status': 'Partial'},
      ]);

      expect(await ExpenseStore.totalIncome(), 0);
      expect(await ExpenseStore.receivableIncome(), 2000);
    });
  });

  group('AnalyticsStore.profitByCrop — partial income', () {
    test('counts the received part of a partial sale', () async {
      SharedPreferences.setMockInitialValues({
        'logged_in_phone': _phone,
        'fields_$_phone': jsonEncode([
          {'id': 'f1', 'name': 'North', 'crop': 'Wheat', 'area': 5, 'unit': 'Acres'},
        ]),
        'sales_$_phone': jsonEncode([
          {'fieldName': 'North', 'netAmount': 10000, 'status': 'Paid', 'date': '01 Mar 2026'},
          {'fieldName': 'North', 'netAmount': 8000, 'receivedAmount': 3000, 'status': 'Partial', 'date': '01 Mar 2026'},
        ]),
      });

      final byCrop = await AnalyticsStore.profitByCrop();
      final wheat = byCrop.firstWhere((c) => c.crop == 'Wheat');
      expect(wheat.income, 13000);
    });
  });

  group('AnalyticsStore.periodReport', () {
    test('season view matches the app-wide totals', () async {
      final year = DateTime.now().year;
      _seedSales([
        {'netAmount': 10000, 'status': 'Paid', 'date': '05 Jun $year'},
        {'netAmount': 5000, 'status': 'Paid', 'date': '05 Jun ${year - 1}'},
      ]);

      final report = await AnalyticsStore.periodReport();
      expect(report.income, await ExpenseStore.totalIncome());
      expect(report.income, 15000);
    });

    test('year view only counts records inside the year', () async {
      final year = DateTime.now().year;
      _seedSales([
        {'netAmount': 10000, 'status': 'Paid', 'date': '05 Jun $year'},
        {'netAmount': 5000, 'status': 'Paid', 'date': '05 Jun ${year - 1}'},
      ]);

      final report = await AnalyticsStore.periodReport(
        from: DateTime(year, 1, 1),
        to: DateTime(year, 12, 31),
      );
      expect(report.income, 10000);
      expect(report.profit, 10000);
    });

    test('range view counts received credit money, not just sales', () async {
      final year = DateTime.now().year;
      SharedPreferences.setMockInitialValues({
        'logged_in_phone': _phone,
        'credits_$_phone': jsonEncode([
          {
            'id': 'c1',
            'type': 'receivable',
            'amount': 40000,
            'paid': 15000,
            'date': '05 Jun $year',
          },
        ]),
      });

      // Season and the same-range view must agree, and both must include the
      // received part of the credit (Rs 15,000) — not ignore it.
      final season = await AnalyticsStore.periodReport();
      final range = await AnalyticsStore.periodReport(
        from: DateTime(year, 1, 1),
        to: DateTime(year, 12, 31),
      );
      expect(range.income, 15000);
      expect(range.income, season.income);
    });
  });
}
