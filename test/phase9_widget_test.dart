import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/utils/season_store.dart';
import 'package:cropbook/features/auth/onboarding_screen.dart';
import 'package:cropbook/features/seasons/seasons_screen.dart';

Widget _wrap(Widget child) => MaterialApp(home: child);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': '3001234567'});
  });

  testWidgets('onboarding shows the first slide then the second on Next',
      (tester) async {
    await tester.pumpWidget(_wrap(const OnboardingScreen()));

    expect(find.text('Track every field'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Know your real profit'), findsOneWidget);
  });

  testWidgets('empty seasons screen offers a one-tap current season',
      (tester) async {
    await tester.pumpWidget(_wrap(const SeasonsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('No season set'), findsWidgets);
    expect(find.text('Add the current season'), findsOneWidget);

    await tester.tap(find.text('Add the current season'));
    await tester.pumpAndSettle();

    final seasons = await SeasonStore.load();
    expect(seasons, hasLength(1));
    expect(seasons.single.name, SeasonStore.currentSuggestion().name);
    expect((await SeasonStore.current())?.id, seasons.single.id);
    expect(find.text(SeasonStore.currentSuggestion().name), findsWidgets);
  });

  testWidgets('the add form saves a season and selects it', (tester) async {
    await tester.pumpWidget(_wrap(const SeasonsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add).last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), 'My Season');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final seasons = await SeasonStore.load();
    expect(seasons, hasLength(1));
    expect(seasons.single.name, 'My Season');
    expect(find.text('My Season'), findsWidgets);
  });

  testWidgets('an empty name is rejected before saving', (tester) async {
    await tester.pumpWidget(_wrap(const SeasonsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add).last);
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField), '');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a season name'), findsOneWidget);
    expect(await SeasonStore.load(), isEmpty);
  });
}
