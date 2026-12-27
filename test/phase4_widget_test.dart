import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/credit_store.dart';
import 'package:cropbook/core/utils/labour_store.dart';
import 'package:cropbook/core/utils/stock_store.dart';
import 'package:cropbook/features/credit/add_credit_screen.dart';
import 'package:cropbook/features/credit/credit_screen.dart';
import 'package:cropbook/features/labour/add_labour_screen.dart';
import 'package:cropbook/features/labour/labour_screen.dart';
import 'package:cropbook/features/stock/add_stock_screen.dart';
import 'package:cropbook/features/stock/stock_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': '3001234567'});
  });

  testWidgets('Labour screen shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LabourScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Labour'), findsWidgets);
    expect(find.text('No labour recorded yet.'), findsOneWidget);
  });

  testWidgets('Add labour form saves a record', (tester) async {
    final router = _router('/labour/add', const AddLabourScreen());
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Test worker');
    await tester.enterText(find.byType(TextFormField).at(2), '1000');
    await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Save labour'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save labour'));
    await tester.pumpAndSettle();

    final saved = await LabourStore.load();
    expect(saved, hasLength(1));
    expect(saved.first.worker, 'Test worker');
    expect(saved.first.amount, 1000);
  });

  testWidgets('Stock screen shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: StockScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Stock'), findsWidgets);
    expect(find.text('No stock items yet.'), findsOneWidget);
  });

  testWidgets('Add stock form saves an item', (tester) async {
    final router = _router('/stock/add', const AddStockScreen());
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Urea');
    await tester.enterText(find.byType(TextFormField).at(1), '4');
    await tester.enterText(find.byType(TextFormField).at(2), '4500');
    await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Save item'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save item'));
    await tester.pumpAndSettle();

    final saved = await StockStore.loadItems();
    expect(saved, hasLength(1));
    expect(saved.first.name, 'Urea');
    expect(saved.first.value, 18000);
  });

  testWidgets('Stock card exposes a visible delete option', (tester) async {
    await StockStore.addItem(
      name: 'Urea',
      category: 'Fertilizer',
      quantity: 4,
      unit: 'bag',
      costPerUnit: 4500,
    );

    await tester.pumpWidget(const MaterialApp(home: StockScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Urea'), findsOneWidget);
    expect(find.byIcon(Icons.more_vert), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();

    expect(await StockStore.loadItems(), isEmpty);
  });


  testWidgets('Credit screen shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CreditScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Credit (udhaar)'), findsWidgets);
    expect(find.text('No credit entries yet.'), findsWidgets);
  });

  testWidgets('Add credit form saves a payable entry', (tester) async {
    final router = _router('/credit/add', const AddCreditScreen());
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Malik Traders');
    await tester.enterText(find.byType(TextFormField).at(2), '5000');
    await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Save entry'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save entry'));
    await tester.pumpAndSettle();

    final saved = await CreditStore.load();
    expect(saved, hasLength(1));
    expect(saved.first.person, 'Malik Traders');
    expect(saved.first.amount, 5000);
    expect(saved.first.type, CreditStore.payable);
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

