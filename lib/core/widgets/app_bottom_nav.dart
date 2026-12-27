import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../localization/app_strings.dart';

/// Shared bottom navigation used by every top-level tab screen.
///
/// Tabs: 0 Home, 1 Fields, 2 Finance, 3 Weather, 4 More.
class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.currentIndex});

  final int currentIndex;

  static const List<String> _routes = [
    '/home',
    '/fields',
    '/expenses',
    '/weather',
    '/profile',
  ];

  @override
  Widget build(BuildContext context) {
    final t = AppStrings.of(context);
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: (index) {
        if (index == currentIndex) return;
        context.go(_routes[index]);
      },
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.home_outlined),
          selectedIcon: const Icon(Icons.home),
          label: t.t('nav_home'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.grass_outlined),
          selectedIcon: const Icon(Icons.grass),
          label: t.t('nav_fields'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.account_balance_wallet_outlined),
          selectedIcon: const Icon(Icons.account_balance_wallet),
          label: t.t('nav_finance'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.cloud_outlined),
          selectedIcon: const Icon(Icons.cloud),
          label: t.t('nav_weather'),
        ),
        NavigationDestination(
          icon: const Icon(Icons.more_horiz_outlined),
          selectedIcon: const Icon(Icons.more_horiz),
          label: t.t('nav_more'),
        ),
      ],
    );
  }
}
