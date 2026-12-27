import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import 'package:cropbook/core/widgets/app_bottom_nav.dart';

void main() {
  testWidgets('Bottom nav navigates to the tapped tab', (tester) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (_, __) => const Scaffold(
            body: Text('home-screen'),
            bottomNavigationBar: AppBottomNav(currentIndex: 0),
          ),
        ),
        GoRoute(
          path: '/fields',
          builder: (_, __) => const Scaffold(
            body: Text('fields-screen'),
            bottomNavigationBar: AppBottomNav(currentIndex: 1),
          ),
        ),
        GoRoute(
          path: '/expenses',
          builder: (_, __) => const Scaffold(body: Text('expenses-screen')),
        ),
        GoRoute(
          path: '/weather',
          builder: (_, __) => const Scaffold(
            body: Text('weather-screen'),
            bottomNavigationBar: AppBottomNav(currentIndex: 3),
          ),
        ),
        GoRoute(
          path: '/profile',
          builder: (_, __) => const Scaffold(body: Text('profile-screen')),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('home-screen'), findsOneWidget);

    await tester.tap(find.text('Fields'));
    await tester.pumpAndSettle();
    expect(find.text('fields-screen'), findsOneWidget);

    await tester.tap(find.text('Weather'));
    await tester.pumpAndSettle();
    expect(find.text('weather-screen'), findsOneWidget);
  });
}
