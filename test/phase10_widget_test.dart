import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/budget_store.dart';
import 'package:cropbook/core/utils/date_helpers.dart';
import 'package:cropbook/core/utils/expense_store.dart';
import 'package:cropbook/core/utils/field_store.dart';
import 'package:cropbook/core/utils/water_turn_store.dart';
import 'package:cropbook/features/expenses/budgets_screen.dart';
import 'package:cropbook/features/water_turns/water_turns_screen.dart';

const _phone = '3001234567';

Widget _wrap(Widget child) => MaterialApp(home: child);

Future<void> _seedField() => FieldStore.addField(
      name: 'North field',
      area: 5,
      unit: 'Acres',
      soilType: 'Loam',
      waterSource: 'Canal',
      crop: 'Wheat',
      status: 'Growing',
      daysGrown: 10,
      daysTotal: 120,
    );

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
  });

  testWidgets('water turns shows the empty state and schedules a turn',
      (tester) async {
    await _seedField();
    await tester.pumpWidget(_wrap(const WaterTurnsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No water turns yet'), findsOneWidget);
    expect(find.text('Schedule a water turn'), findsOneWidget);

    await tester.tap(find.text('Schedule a water turn'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, '4');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final turns = await WaterTurnStore.load();
    expect(turns, hasLength(1));
    expect(turns.single.fieldName, 'North field');
    expect(find.text('North field'), findsWidgets);
  });

  testWidgets('water turns needs a field before scheduling', (tester) async {
    await tester.pumpWidget(_wrap(const WaterTurnsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Schedule a water turn'));
    await tester.pumpAndSettle();

    expect(find.text('Add a field first'), findsOneWidget);
    expect(await WaterTurnStore.load(), isEmpty);
  });

  testWidgets('budgets empty state saves a category budget', (tester) async {
    await tester.pumpWidget(_wrap(const BudgetsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No category budgets yet'), findsOneWidget);

    await tester.tap(find.text('Add a category budget'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '20000');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final budgets = await BudgetStore.loadCategoryBudgets();
    expect(budgets['Seeds'], 20000);
    expect(find.text('Seeds'), findsWidgets);
  });

  testWidgets('budgets warns when a category is over this month',
      (tester) async {
    await BudgetStore.setCategoryBudget('Seeds', 100);
    await ExpenseStore.addExpense(
      amount: 500,
      category: 'Seeds',
      fieldName: '',
      date: DateHelpers.format(DateTime.now()),
      paidBy: 'Cash',
      note: '',
    );

    await tester.pumpWidget(_wrap(const BudgetsScreen()));
    await tester.pumpAndSettle();

    expect(
      find.text('Some categories are over budget this month'),
      findsOneWidget,
    );
    expect(find.text('Over budget · Rs 400'), findsOneWidget);
  });
}
