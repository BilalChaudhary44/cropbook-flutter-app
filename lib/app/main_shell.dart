import 'package:flutter/material.dart';
import '../core/widgets/app_bottom_nav.dart';

/// A shared page scaffold for secondary screens.
///
/// It gives every new screen the themed app bar and the shared bottom
/// navigation, so they match the rest of the app automatically.
class MainShell extends StatelessWidget {
  final String title;
  final Widget body;
  final int navIndex;
  final List<Widget>? actions;
  final Widget? floatingActionButton;

  const MainShell({
    super.key,
    required this.title,
    required this.body,
    this.navIndex = 4,
    this.actions,
    this.floatingActionButton,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: AppBottomNav(currentIndex: navIndex),
    );
  }
}
