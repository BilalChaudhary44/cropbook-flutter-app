import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cropbook/core/data/tips.dart';
import 'package:cropbook/core/utils/reminder_store.dart';
import 'package:cropbook/features/activities/activities_screen.dart';
import 'package:cropbook/features/reminders/add_reminder_screen.dart';
import 'package:cropbook/features/reminders/reminders_screen.dart';
import 'package:cropbook/features/tips/tips_screen.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({'logged_in_phone': '3001234567'});
  });

  testWidgets('Activities screen shows the empty state with no records',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ActivitiesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Farm activities'), findsOneWidget);
    expect(find.text('No activities recorded yet.'), findsOneWidget);
  });

  testWidgets('Tips screen lists tips and filters by category',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: TipsScreen()));
    await tester.pumpAndSettle();

    expect(find.text("Today's tip"), findsOneWidget);
    // A known tip title from the English list. It may also be featured as
    // "today's tip", so allow one or two matches.
    expect(find.text('Irrigate early in the morning'), findsWidgets);

    // Filter to Pests — the pest tips are shown and the irrigation tip is
    // gone from the list. It can still be featured as "today's tip", so the
    // expectation depends on today's rotation.
    await tester.tap(find.widgetWithText(ChoiceChip, 'Pests'));
    await tester.pumpAndSettle();
    final irrigationIsTodaysTip =
        Tips.today().titleFor(false) == 'Irrigate early in the morning';
    expect(
      find.text('Irrigate early in the morning'),
      irrigationIsTodaysTip ? findsOneWidget : findsNothing,
    );
    expect(find.text('Scout your field weekly'), findsWidgets);
  });

  testWidgets('Reminders screen shows the empty state', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RemindersScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('No reminders yet.'), findsOneWidget);
  });

  testWidgets('Add reminder form saves a reminder', (tester) async {
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => context.push('/reminders/add'),
                child: const Text('open'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/reminders/add',
          builder: (_, __) => const AddReminderScreen(),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Reminder title'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).first,
      'Irrigate north field',
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Save reminder'));
    await tester.pumpAndSettle();

    final saved = await ReminderStore.load();
    expect(saved, hasLength(1));
    expect(saved.first.title, 'Irrigate north field');
  });
}
