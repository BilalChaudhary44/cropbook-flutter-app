import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/localization/app_strings.dart';
import 'package:cropbook/core/utils/budget_store.dart';
import 'package:cropbook/core/utils/date_helpers.dart';
import 'package:cropbook/core/utils/water_turn_store.dart';

const _phone = '3001234567';

String _d(DateTime date) => DateHelpers.format(date);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
  });

  group('WaterTurn', () {
    test('JSON round-trip keeps every field', () {
      const turn = WaterTurn(
        id: 'w1',
        fieldId: 'f1',
        fieldName: 'North field',
        source: 'Tubewell',
        date: '20 Oct 2026',
        startTime: '06:00 AM',
        hours: 4,
        status: 'Scheduled',
        note: 'Tail end',
      );
      final copy = WaterTurn.fromJson(turn.toJson());
      expect(copy.id, turn.id);
      expect(copy.fieldId, turn.fieldId);
      expect(copy.fieldName, turn.fieldName);
      expect(copy.source, turn.source);
      expect(copy.date, turn.date);
      expect(copy.startTime, turn.startTime);
      expect(copy.hours, turn.hours);
      expect(copy.status, turn.status);
      expect(copy.note, turn.note);
    });

    test('day parses the stored date and status helpers work', () {
      const turn = WaterTurn(
        id: 'w1',
        fieldId: 'f1',
        fieldName: 'North',
        source: 'Canal',
        date: '20 Oct 2026',
        startTime: '06:00 AM',
        hours: 4,
        status: 'Done',
      );
      expect(turn.day, DateTime(2026, 10, 20));
      expect(turn.isDone, isTrue);
      expect(turn.isScheduled, isFalse);
    });
  });

  group('WaterTurnStore', () {
    test('adds turns and loads the newest first', () async {
      await WaterTurnStore.add(
        fieldId: 'f1',
        fieldName: 'North',
        source: 'Canal',
        date: _d(DateTime(2026, 10, 20)),
        startTime: '06:00 AM',
        hours: 4,
      );
      await WaterTurnStore.add(
        fieldId: 'f2',
        fieldName: 'South',
        source: 'Tubewell',
        date: _d(DateTime(2026, 10, 25)),
        startTime: '07:00 AM',
        hours: 3,
      );

      final turns = await WaterTurnStore.load();
      expect(turns, hasLength(2));
      expect(turns.first.fieldName, 'South');
      expect(turns.last.fieldName, 'North');
    });

    test('update keeps the id and changes the fields', () async {
      final turn = await WaterTurnStore.add(
        fieldId: 'f1',
        fieldName: 'North',
        source: 'Canal',
        date: _d(DateTime(2026, 10, 20)),
        startTime: '06:00 AM',
        hours: 4,
      );
      await WaterTurnStore.update(turn.copyWith(hours: 6, source: 'Rain'));

      final loaded = (await WaterTurnStore.load()).single;
      expect(loaded.id, turn.id);
      expect(loaded.hours, 6);
      expect(loaded.source, 'Rain');
    });

    test('setStatus changes only the status', () async {
      final turn = await WaterTurnStore.add(
        fieldId: 'f1',
        fieldName: 'North',
        source: 'Canal',
        date: _d(DateTime(2026, 10, 20)),
        startTime: '06:00 AM',
        hours: 4,
      );
      await WaterTurnStore.setStatus(turn.id, 'Done');

      final loaded = (await WaterTurnStore.load()).single;
      expect(loaded.status, 'Done');
      expect(loaded.hours, 4);
      expect(loaded.fieldName, 'North');
    });

    test('delete removes the turn', () async {
      final turn = await WaterTurnStore.add(
        fieldId: 'f1',
        fieldName: 'North',
        source: 'Canal',
        date: _d(DateTime(2026, 10, 20)),
        startTime: '06:00 AM',
        hours: 4,
      );
      await WaterTurnStore.delete(turn.id);
      expect(await WaterTurnStore.load(), isEmpty);
    });

    test('forField filters by field id', () async {
      await WaterTurnStore.add(
        fieldId: 'f1',
        fieldName: 'North',
        source: 'Canal',
        date: _d(DateTime(2026, 10, 20)),
        startTime: '06:00 AM',
        hours: 4,
      );
      await WaterTurnStore.add(
        fieldId: 'f2',
        fieldName: 'South',
        source: 'Canal',
        date: _d(DateTime(2026, 10, 21)),
        startTime: '06:00 AM',
        hours: 4,
      );

      final north = await WaterTurnStore.forField('f1');
      expect(north, hasLength(1));
      expect(north.single.fieldId, 'f1');
    });

    test('upcoming returns scheduled turns in the next seven days', () async {
      Future<void> add(DateTime date, {String status = 'Scheduled'}) =>
          WaterTurnStore.add(
            fieldId: 'f1',
            fieldName: 'North',
            source: 'Canal',
            date: _d(date),
            startTime: '06:00 AM',
            hours: 4,
            status: status,
          );

      await add(DateTime(2026, 10, 20)); // inside
      await add(DateTime(2026, 10, 15)); // past
      await add(DateTime(2026, 10, 22), status: 'Done'); // not scheduled
      await add(DateTime(2026, 10, 26)); // last day inside
      await add(DateTime(2026, 10, 30)); // beyond the window

      final upcoming = await WaterTurnStore.upcoming(
        now: DateTime(2026, 10, 19),
        days: 7,
      );
      expect(upcoming, hasLength(2));
      expect(upcoming.first.day, DateTime(2026, 10, 20));
      expect(upcoming.last.day, DateTime(2026, 10, 26));
    });
  });

  group('BudgetStore category budgets', () {
    test('set, update and remove a category budget', () async {
      await BudgetStore.setCategoryBudget('Seeds', 20000);
      expect((await BudgetStore.loadCategoryBudgets())['Seeds'], 20000);

      await BudgetStore.setCategoryBudget('Seeds', 30000);
      expect((await BudgetStore.loadCategoryBudgets())['Seeds'], 30000);

      await BudgetStore.setCategoryBudget('Seeds', 0);
      expect(await BudgetStore.loadCategoryBudgets(), isEmpty);
    });

    test('clearCategoryBudget only removes the one category', () async {
      await BudgetStore.setCategoryBudget('Seeds', 20000);
      await BudgetStore.setCategoryBudget('Fuel', 15000);

      await BudgetStore.clearCategoryBudget('Seeds');
      final budgets = await BudgetStore.loadCategoryBudgets();
      expect(budgets.containsKey('Seeds'), isFalse);
      expect(budgets['Fuel'], 15000);
    });

    test('non-positive amounts are never stored', () async {
      await BudgetStore.saveCategoryBudgets({
        'Seeds': 10000,
        'Fuel': 0,
        'Water': -5,
      });
      final budgets = await BudgetStore.loadCategoryBudgets();
      expect(budgets, {'Seeds': 10000});
    });

    test('the category list matches the expense categories', () {
      expect(
        BudgetStore.categories,
        ['Seeds', 'Fertilizer', 'Labour', 'Fuel', 'Machinery', 'Water', 'Spray', 'Other'],
      );
    });
  });

  test('water turn and budget strings exist in both languages', () {
    const en = AppStrings(Locale('en'));
    const ur = AppStrings(Locale('ur'));
    expect(en.t('water_turns'), 'Water turns');
    expect(ur.t('water_turns'), isNot('water_turns'));
    expect(en.t('budgets'), 'Budgets');
    expect(ur.t('budget_cat_over'), isNot('budget_cat_over'));
    expect(ur.t('water_turn_done'), isNot('water_turn_done'));
  });
}
