import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/machinery_store.dart';
import 'package:cropbook/features/calculators/calculator_screen.dart';
import 'package:cropbook/features/lease/lease_screen.dart';
import 'package:cropbook/features/machinery/add_machinery_screen.dart';
import 'package:cropbook/features/machinery/machinery_screen.dart';
import 'package:cropbook/features/pests/pest_screen.dart';
import 'package:cropbook/features/search/search_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': '3001234567'});
  });

  testWidgets('Machinery screen shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: MachineryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Machinery & fuel'), findsWidgets);
    expect(find.text('No machines yet'), findsOneWidget);
  });

  testWidgets('Add machinery form saves a machine', (tester) async {
    final router = _router('/machinery/add', const AddMachineryScreen());
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).at(0), 'Test Tractor');
    await tester.ensureVisible(
        find.widgetWithText(ElevatedButton, 'Save machine'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save machine'));
    await tester.pumpAndSettle();

    final saved = await MachineryStore.load();
    expect(saved, hasLength(1));
    expect(saved.first.name, 'Test Tractor');
    expect(saved.first.type, 'Tractor');
  });

  testWidgets('Pest screen shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: PestScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Pest diary'), findsWidgets);
    expect(find.text('No pest records yet'), findsOneWidget);
  });

  testWidgets('Lease screen shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LeaseScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Land lease & batai'), findsWidgets);
    expect(find.text('No lease agreements yet'), findsOneWidget);
  });

  testWidgets('Calculator screen computes seed needed live', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CalculatorScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Farm calculators'), findsWidgets);
    expect(find.text('Seed needed: 50 kg'), findsOneWidget);
    expect(find.text('Seed cost: Rs 5,000'), findsOneWidget);
  });

  testWidgets('Search screen shows the empty hint', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SearchScreen()));
    await tester.pumpAndSettle();

    expect(
      find.text('Type a name, crop, buyer or note to search every record on your phone.'),
      findsOneWidget,
    );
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
