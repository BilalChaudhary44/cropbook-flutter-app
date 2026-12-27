import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/demo_data.dart';
import 'package:cropbook/core/utils/field_store.dart';
import 'package:cropbook/features/expenses/add_expense_screen.dart';

const _phone = '3001234567';

Map<String, dynamic> _field(String id, String name) => {
      'id': id,
      'name': name,
      'area': 5,
      'unit': 'Acres',
    };

void main() {
  test('loadFields drops duplicate records that share an id', () async {
    SharedPreferences.setMockInitialValues({
      'logged_in_phone': _phone,
      'fields_$_phone': jsonEncode([
        {'id': 'demo-f1', 'name': 'North Field'},
        {'id': 'demo-f2', 'name': 'Tube-well Field'},
        {'id': 'demo-f1', 'name': 'North Field'},
      ]),
    });

    final fields = await FieldStore.loadFields();
    expect(fields.map((f) => f['id']).toList(), ['demo-f1', 'demo-f2']);
  });

  test('loading demo data twice does not duplicate records', () async {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});

    expect(await DemoDataService.load(), isTrue);
    expect(await DemoDataService.load(), isTrue);

    final fields = await FieldStore.loadFields();
    final ids = fields.map((f) => f['id']).toList();
    expect(ids.toSet().length, ids.length);
    expect(ids.where((id) => id == 'demo-f1').length, 1);
  });

  test('uniqueFieldNames drops duplicate and empty names', () {
    final names = FieldStore.uniqueFieldNames([
      {'name': 'North Field'},
      {'name': 'North Field'},
      {'name': 'Tube-well Field'},
      {'name': ''},
    ]);

    expect(names, ['North Field', 'Tube-well Field']);
  });

  testWidgets('Add expense handles duplicate field names safely',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'logged_in_phone': _phone,
      'fields_$_phone': jsonEncode([
        _field('a', 'North Field'),
        _field('b', 'North Field'),
      ]),
    });

    await tester.pumpWidget(const MaterialApp(home: AddExpenseScreen()));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('North Field'), findsOneWidget);
  });
}
