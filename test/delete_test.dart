import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/expense_store.dart';
import 'package:cropbook/core/utils/record_store.dart';
import 'package:cropbook/core/utils/sale_store.dart';
import 'package:cropbook/core/utils/field_store.dart';

const _phone = '3001234567';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
  });

  test('expense can be added then deleted', () async {
    await ExpenseStore.addExpense(
      amount: 500,
      category: 'Labour',
      fieldName: 'Field A',
      date: '01 Jan 2026',
      paidBy: 'Cash',
      note: '',
    );
    expect((await ExpenseStore.loadExpenses()).length, 1);

    final id = (await ExpenseStore.loadExpenses()).first['id'].toString();
    await ExpenseStore.deleteExpense(id);
    expect(await ExpenseStore.loadExpenses(), isEmpty);
  });

  test('fertilizer record can be added then deleted', () async {
    await RecordStore.addFertilizer(
      fieldId: '1',
      fieldName: 'Field A',
      product: 'Urea',
      date: '01 Jan 2026',
      quantity: 2,
      cost: 6000,
    );
    expect((await RecordStore.loadFertilizer()).length, 1);

    final id = (await RecordStore.loadFertilizer()).first['id'].toString();
    await RecordStore.deleteFertilizer(id);
    expect(await RecordStore.loadFertilizer(), isEmpty);
  });

  test('sale can be added then deleted', () async {
    await SaleStore.addSale(
      fieldName: 'Field A',
      buyer: 'Market',
      quantity: 40,
      rate: 2000,
      date: '01 Jan 2026',
      commissionPercent: 2,
      status: 'Paid',
      note: '',
    );
    expect((await SaleStore.loadSales()).length, 1);

    final id = (await SaleStore.loadSales()).first['id'].toString();
    await SaleStore.deleteSale(id);
    expect(await SaleStore.loadSales(), isEmpty);
  });

  test('field can be added then deleted', () async {
    await FieldStore.addField(
      name: 'Field A',
      area: 5,
      unit: 'Acres',
      soilType: 'Loamy',
      waterSource: 'Canal',
      crop: 'Wheat',
      status: 'Growing',
      daysGrown: 0,
      daysTotal: 120,
    );
    expect((await FieldStore.loadFields()).length, 1);

    final id = (await FieldStore.loadFields()).first['id'].toString();
    await FieldStore.deleteField(id);
    expect(await FieldStore.loadFields(), isEmpty);
  });
}
