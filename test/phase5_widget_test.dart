import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/sale_store.dart';
import 'package:cropbook/features/harvest_sales/add_sale_screen.dart';
import 'package:cropbook/features/harvest_sales/harvests_screen.dart';
import 'package:cropbook/features/harvest_sales/sales_screen.dart';
import 'package:cropbook/features/reports/crop_analytics_screen.dart';
import 'package:cropbook/features/reports/reports_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': '3001234567'});
  });

  testWidgets('Sales screen shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SalesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No sales yet'), findsOneWidget);
  });

  testWidgets('Harvests screen shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: HarvestsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No harvest recorded yet.'), findsOneWidget);
  });

  testWidgets('Add sale form saves a paid sale', (tester) async {
    final router = _router('/sales/add', const AddSaleScreen());
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Test buyer');
    await tester.enterText(find.byType(TextFormField).at(1), '80');
    await tester.enterText(find.byType(TextFormField).at(2), '3000');
    await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Save sale'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save sale'));
    await tester.pumpAndSettle();

    final sales = await SaleStore.loadSales();
    expect(sales, hasLength(1));
    expect(sales.first['status'], 'Paid');
    expect((sales.first['netAmount'] as num).toDouble(), closeTo(237600, 0.01));
    expect((sales.first['receivedAmount'] as num).toDouble(),
        closeTo(237600, 0.01));
  });

  testWidgets('Add sale form records a partial payment', (tester) async {
    final router = _router('/sales/add', const AddSaleScreen());
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Test buyer');
    await tester.enterText(find.byType(TextFormField).at(1), '80');
    await tester.enterText(find.byType(TextFormField).at(2), '3000');

    await tester.ensureVisible(find.text('Partial'));
    await tester.tap(find.text('Partial'));
    await tester.pumpAndSettle();

    // The received amount field appears after the commission field.
    await tester.enterText(find.byType(TextFormField).at(4), '1000');
    await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Save sale'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save sale'));
    await tester.pumpAndSettle();

    final sale = (await SaleStore.loadSales()).first;
    expect(sale['status'], 'Partial');
    expect((sale['receivedAmount'] as num).toDouble(), 1000);
  });

  testWidgets('Reports screen renders with period filter chips',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReportsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Profit & Loss'), findsWidgets);
    expect(find.text('Season'), findsWidgets);
    expect(find.text('This year'), findsWidgets);
    expect(find.text('Custom'), findsWidgets);
  });

  testWidgets('Crop analytics screen shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CropAnalyticsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Add a field first to see crop analytics.'),
        findsOneWidget);
  });
}

GoRouter _router(String path, Widget screen) {
  return GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => context.push(path),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      GoRoute(path: path, builder: (_, __) => screen),
    ],
  );
}
