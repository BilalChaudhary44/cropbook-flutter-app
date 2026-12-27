import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/market_rates_store.dart';
import 'package:cropbook/features/market_rates/market_rates_screen.dart';

const _phone = '3001234567';

Widget _wrap(Widget child) => MaterialApp(home: child);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': _phone});
  });

  testWidgets('market rates shows the empty state when nothing is saved',
      (tester) async {
    await tester.pumpWidget(_wrap(const MarketRatesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No market prices yet'), findsOneWidget);
    expect(find.text('Market rates'), findsOneWidget);
    expect(find.text('My prices'), findsOneWidget);
  });

  testWidgets('adding a manual price shows it under My prices',
      (tester) async {
    await tester.pumpWidget(_wrap(const MarketRatesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add my price'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'Onion');
    await tester.enterText(find.byType(TextFormField).last, '1500');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final manual = await MarketRateStore.loadManual();
    expect(manual, hasLength(1));
    expect(manual.single.commodity, 'Onion');
    expect(manual.single.fqpMaund, closeTo(1500, 0.01));
    expect(find.text('Onion'), findsWidgets);
  });

  testWidgets('the manual form needs a crop and a price', (tester) async {
    await tester.pumpWidget(_wrap(const MarketRatesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add my price'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a crop'), findsOneWidget);
    expect(find.text('Enter a price'), findsOneWidget);
    expect(await MarketRateStore.loadManual(), isEmpty);
  });
}
