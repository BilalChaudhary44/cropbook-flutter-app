import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/date_helpers.dart';
import 'package:cropbook/core/utils/reminder_store.dart';
import 'package:cropbook/core/utils/user_store.dart';
import 'package:cropbook/core/utils/water_turn_store.dart';
import 'package:cropbook/features/dashboard/dashboard_screen.dart';

const _phone = '3001234567';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await initializeDateFormatting('en');
    await UserStore.registerUser(
      fullName: 'Demo Farmer',
      phone: _phone,
      farmName: 'Green Farm',
      location: 'Sahiwal',
      landAcres: 12,
      password: 'secret123',
    );
    await UserStore.login(phone: _phone, password: 'secret123');
  });

  testWidgets('upcoming work shows reminders and water turns', (tester) async {
    final now = DateTime.now();
    final reminder = await ReminderStore.add(
      title: 'Irrigate North Field',
      type: 'irrigation',
      due: now.add(const Duration(days: 1)),
      fieldName: 'North Field',
    );
    await WaterTurnStore.add(
      fieldId: 'f1',
      fieldName: 'South Field',
      source: 'Canal',
      date: DateHelpers.format(now.add(const Duration(days: 3))),
      startTime: '06:00',
      hours: 2,
    );

    await tester.pumpWidget(const MaterialApp(home: DashboardScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Irrigate North Field'), findsOneWidget);
    expect(find.textContaining('South Field · 06:00'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Irrigate North Field'),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Irrigate North Field'));
    await tester.pumpAndSettle();

    final stored = await ReminderStore.load();
    expect(stored.firstWhere((r) => r.id == reminder.id).done, isTrue);
  });
}
