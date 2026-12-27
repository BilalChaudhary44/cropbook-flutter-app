import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/features/crops/crop_library_screen.dart';
import 'package:cropbook/features/crops/crop_calendar_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': '3001234567'});
  });

  testWidgets('Crop library lists crops and can filter by season',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/crops',
      routes: [
        GoRoute(path: '/crops', builder: (_, __) => const CropLibraryScreen()),
        GoRoute(
          path: '/crops/calendar',
          builder: (_, __) => const CropCalendarScreen(),
        ),
        GoRoute(
          path: '/crops/:name',
          builder: (_, __) => const Scaffold(body: Text('detail')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Wheat'), findsOneWidget);

    // Filter to the Kharif season — Wheat is Rabi and must disappear.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Kharif'));
    await tester.pumpAndSettle();
    expect(find.text('Wheat'), findsNothing);
    expect(find.text('Cotton'), findsOneWidget);
  });

  testWidgets('Crop calendar opens and shows a month selector',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/crops/calendar',
      routes: [
        GoRoute(
          path: '/crops/calendar',
          builder: (_, __) => const CropCalendarScreen(),
        ),
        GoRoute(
          path: '/crops/:name',
          builder: (_, __) => const Scaffold(body: Text('detail')),
        ),
        GoRoute(
          path: '/fields/:id',
          builder: (_, __) => const Scaffold(body: Text('field')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    // A month chip from the selector is present.
    expect(find.text('Jan'), findsOneWidget);
    expect(find.text('Jun'), findsOneWidget);
  });
}
