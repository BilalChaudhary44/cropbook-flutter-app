import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/field_store.dart';
import 'package:cropbook/features/weather/alerts_screen.dart';

const _phone = '3001234567';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
  });

  test('field location is stored for weather alerts', () async {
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
      location: 'Faisalabad',
    );

    final fields = await FieldStore.loadFields();
    expect(fields.first['location'], 'Faisalabad');
  });

  testWidgets('Alerts screen shows empty state when there are no fields',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AlertsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No alerts right now'), findsOneWidget);
  });
}
