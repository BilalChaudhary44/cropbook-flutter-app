import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/features/records/add_fertilizer_screen.dart';
import 'package:cropbook/core/utils/record_store.dart';

const _phone = '3001234567';

void main() {
  testWidgets('Add fertilizer form saves a record', (tester) async {
    SharedPreferences.setMockInitialValues({
      'logged_in_phone': _phone,
      'fields_$_phone': jsonEncode([
        {
          'id': '1',
          'name': 'Field A',
          'area': 5,
          'unit': 'Acres',
          'crop': 'Wheat',
        }
      ]),
    });

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: '/add',
          builder: (_, __) => const AddFertilizerScreen(),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    router.push('/add');
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), '2');
    await tester.enterText(fields.at(1), '6000');

    await tester.tap(find.widgetWithText(ElevatedButton, 'Save record'));
    await tester.pumpAndSettle();

    final records = await RecordStore.loadFertilizer();
    expect(records.length, 1);
    expect(records.first['product'], 'Urea');
    expect(records.first['quantity'], 2);
    expect((records.first['cost'] as num).toDouble(), 6000);
  });
}
