import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/analytics_store.dart';
import 'package:cropbook/core/utils/credit_store.dart';
import 'package:cropbook/core/utils/date_helpers.dart';
import 'package:cropbook/core/utils/expense_store.dart';
import 'package:cropbook/core/utils/labour_store.dart';
import 'package:cropbook/core/utils/stock_store.dart';

const _phone = '3001234567';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
  });

  group('LabourStore', () {
    test('add stores a record and computes cost as days × rate', () async {
      final r = await LabourStore.add(
        worker: 'Akram + 4 men',
        workType: 'Sowing',
        fieldName: 'North Field',
        date: '05 Mar 2026',
        days: 3,
        rate: 1500,
      );

      expect(r.id.isNotEmpty, isTrue);
      expect(r.amount, 4500);

      final list = await LabourStore.load();
      expect(list, hasLength(1));
      expect(list.first.worker, 'Akram + 4 men');
      expect(list.first.workType, 'Sowing');
      expect(list.first.paid, isFalse);
    });

    test('togglePaid flips paid, unpaidTotal and totalCost track it', () async {
      final a = await LabourStore.add(
        worker: 'A',
        workType: 'Weeding',
        date: '01 Mar 2026',
        days: 1,
        rate: 1000,
      );
      await LabourStore.add(
        worker: 'B',
        workType: 'Harvest',
        date: '02 Mar 2026',
        days: 2,
        rate: 1000,
      );

      expect(await LabourStore.totalCost(), 3000);
      expect(await LabourStore.unpaidTotal(), 3000);

      await LabourStore.togglePaid(a.id);
      expect(await LabourStore.unpaidTotal(), 2000);
    });

    test('sorted lists newest first by real date, not string order', () async {
      await LabourStore.add(
        worker: 'Jan',
        workType: 'Other',
        date: '05 Jan 2026',
        days: 1,
        rate: 100,
      );
      await LabourStore.add(
        worker: 'Feb',
        workType: 'Other',
        date: '20 Feb 2026',
        days: 1,
        rate: 100,
      );
      await LabourStore.add(
        worker: 'Mar',
        workType: 'Other',
        date: '05 Mar 2026',
        days: 1,
        rate: 100,
      );

      final sorted = await LabourStore.sorted();
      expect(sorted.map((r) => r.worker).toList(), ['Mar', 'Feb', 'Jan']);
    });

    test('byWorkType groups cost and delete removes a record', () async {
      await LabourStore.add(
        worker: 'A',
        workType: 'Sowing',
        date: '01 Mar 2026',
        days: 1,
        rate: 500,
      );
      final b = await LabourStore.add(
        worker: 'B',
        workType: 'Sowing',
        date: '02 Mar 2026',
        days: 2,
        rate: 500,
      );
      await LabourStore.add(
        worker: 'C',
        workType: 'Harvest',
        date: '03 Mar 2026',
        days: 1,
        rate: 900,
      );

      final byType = await LabourStore.byWorkType();
      expect(byType['Sowing'], 1500);
      expect(byType['Harvest'], 900);

      await LabourStore.delete(b.id);
      expect(await LabourStore.totalCost(), 1400);
    });
  });

  group('StockStore', () {
    test('addItem, totalValue and deleteItem work', () async {
      final item = await StockStore.addItem(
        name: 'Urea',
        category: 'Fertilizer',
        quantity: 4,
        unit: 'bag',
        reorderLevel: 2,
        costPerUnit: 4500,
      );

      expect(item.id.isNotEmpty, isTrue);
      expect(item.value, 18000);
      expect(await StockStore.totalValue(), 18000);

      await StockStore.deleteItem(item.id);
      expect(await StockStore.loadItems(), isEmpty);
    });

    test('move updates on-hand quantity and never goes below zero', () async {
      final item = await StockStore.addItem(
        name: 'DAP',
        category: 'Fertilizer',
        quantity: 10,
        unit: 'bag',
        costPerUnit: 100,
      );

      await StockStore.move(item.id, isIn: true, quantity: 5, date: '01 Mar 2026');
      var reloaded = (await StockStore.loadItems()).first;
      expect(reloaded.quantity, 15);

      await StockStore.move(item.id, isIn: false, quantity: 8, date: '02 Mar 2026');
      reloaded = (await StockStore.loadItems()).first;
      expect(reloaded.quantity, 7);

      await StockStore.move(item.id, isIn: false, quantity: 100, date: '03 Mar 2026');
      reloaded = (await StockStore.loadItems()).first;
      expect(reloaded.quantity, 0);

      expect(await StockStore.loadMoves(), hasLength(3));
    });

    test('lowStock reports items at or below their reorder level', () async {
      await StockStore.addItem(
        name: 'Plenty',
        category: 'Seed',
        quantity: 100,
        unit: 'kg',
        reorderLevel: 10,
      );
      await StockStore.addItem(
        name: 'Scarce',
        category: 'Seed',
        quantity: 5,
        unit: 'kg',
        reorderLevel: 5,
      );

      final low = await StockStore.lowStock();
      expect(low, hasLength(1));
      expect(low.first.name, 'Scarce');
    });

    test('deleteItem also removes its movement history', () async {
      final item = await StockStore.addItem(
        name: 'Spray',
        category: 'Pesticide',
        quantity: 2,
        unit: 'litre',
      );
      await StockStore.move(item.id, isIn: true, quantity: 1, date: '01 Mar 2026');
      expect(await StockStore.loadMoves(), hasLength(1));

      await StockStore.deleteItem(item.id);
      expect(await StockStore.loadMoves(), isEmpty);
    });
  });

  group('CreditStore', () {
    test('payable and receivable totals follow the money model', () async {
      await CreditStore.add(
        person: 'Malik Traders',
        type: CreditStore.payable,
        amount: 25000,
        date: '01 Mar 2026',
      );
      await CreditStore.add(
        person: 'Haji Karim',
        type: CreditStore.receivable,
        amount: 40000,
        date: '02 Mar 2026',
      );

      // The full payable is a cost; the receivable counts as income only once
      // received (nothing received yet).
      expect(await CreditStore.totalPayable(), 25000);
      expect(await CreditStore.totalReceived(), 0);
      expect(await CreditStore.receivableOutstanding(), 40000);
      expect(await CreditStore.payableOutstanding(), 25000);
    });

    test('addPayment caps at the full amount and settle marks it settled',
        () async {
      final e = await CreditStore.add(
        person: 'Haji Karim',
        type: CreditStore.receivable,
        amount: 10000,
        date: '02 Mar 2026',
      );

      await CreditStore.addPayment(e.id, 4000);
      var reloaded = (await CreditStore.load()).first;
      expect(reloaded.paid, 4000);
      expect(reloaded.outstanding, 6000);
      expect(reloaded.settled, isFalse);

      await CreditStore.addPayment(e.id, 99999);
      reloaded = (await CreditStore.load()).first;
      expect(reloaded.paid, 10000);
      expect(reloaded.settled, isTrue);

      expect(await CreditStore.totalReceived(), 10000);
    });
  });

  group('money model integration', () {
    test('totalExpense adds labour cost and full credit payables', () async {
      SharedPreferences.setMockInitialValues({
        'logged_in_phone': _phone,
        'expenses_$_phone': jsonEncode([
          {'amount': 700, 'category': 'Labour'},
        ]),
        'labour_$_phone': jsonEncode([
          {
            'id': 'x',
            'worker': 'A',
            'workType': 'Sowing',
            'fieldName': '',
            'date': '01 Mar 2026',
            'days': 2,
            'rate': 1000,
            'paid': false,
            'note': '',
          },
        ]),
        'credits_$_phone': jsonEncode([
          {
            'id': 'y',
            'person': 'Malik Traders',
            'phone': '',
            'type': 'payable',
            'amount': 5000,
            'paid': 0,
            'date': '02 Mar 2026',
            'dueDate': '',
            'fieldName': '',
            'note': '',
          },
        ]),
      });

      // 700 (manual labour) + 2000 (hired labour) + 5000 (payable) = 7700
      expect(await ExpenseStore.totalExpense(), 7700);
    });

    test('totalIncome adds the received part of credit receivables', () async {
      SharedPreferences.setMockInitialValues({
        'logged_in_phone': _phone,
        'sales_$_phone': jsonEncode([
          {'netAmount': 10000, 'status': 'Paid'},
        ]),
        'credits_$_phone': jsonEncode([
          {
            'id': 'y',
            'person': 'Haji Karim',
            'phone': '',
            'type': 'receivable',
            'amount': 40000,
            'paid': 15000,
            'date': '02 Mar 2026',
            'dueDate': '',
            'fieldName': '',
            'note': '',
          },
        ]),
      });

      expect(await ExpenseStore.totalIncome(), 25000);
    });
  });

  group('analytics includes labour and credit', () {
    test('monthlyTotals adds labour expense and receivable income', () async {
      final now = DateTime.now();
      final thisMonth = DateHelpers.format(now);

      SharedPreferences.setMockInitialValues({
        'logged_in_phone': _phone,
        'labour_$_phone': jsonEncode([
          {
            'id': 'l',
            'worker': 'A',
            'workType': 'Sowing',
            'fieldName': '',
            'date': thisMonth,
            'days': 1,
            'rate': 800,
            'paid': false,
            'note': '',
          },
        ]),
        'credits_$_phone': jsonEncode([
          {
            'id': 'c',
            'person': 'Buyer',
            'phone': '',
            'type': 'receivable',
            'amount': 5000,
            'paid': 2000,
            'date': thisMonth,
            'dueDate': '',
            'fieldName': '',
            'note': '',
          },
        ]),
      });

      final totals = await AnalyticsStore.monthlyTotals();
      final last = totals.last;
      expect(last.expense, 800); // labour
      expect(last.income, 2000); // received part of the receivable
    });
  });
}
