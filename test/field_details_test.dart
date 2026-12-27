import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/features/fields/field_details_screen.dart';
import 'package:cropbook/core/utils/field_store.dart';

const _phone = '3001234567';

void main() {
  testWidgets('Field details show real data and can delete the field',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'logged_in_phone': _phone,
      'fields_$_phone': jsonEncode([
        {
          'id': '1',
          'name': 'Field A',
          'area': 5,
          'unit': 'Acres',
          'soilType': 'Loamy',
          'crop': 'Wheat',
          'status': 'Growing',
          'daysGrown': 10,
          'daysTotal': 30,
        }
      ]),
      'sowing_$_phone': jsonEncode([
        {'id': 's1', 'fieldId': '1', 'fieldName': 'Field A', 'cost': 5000}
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
          path: '/fields/:id',
          builder: (_, state) =>
              FieldDetailsScreen(fieldId: state.pathParameters['id']!),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    router.push('/fields/1');
    await tester.pumpAndSettle();

    // Real field name (not the old mock 'Field A' with canned stats).
    expect(find.text('Field A'), findsOneWidget);
    // Spent = sowing cost 5000 from the store.
    expect(find.text('Rs 5,000'), findsOneWidget);

    // Delete and confirm.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(await FieldStore.loadFields(), isEmpty);
  });
}
