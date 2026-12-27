import 'package:flutter/material.dart';

import '../../app/app_theme.dart';

/// Standard surface panel used across CropBook.
///
/// Uses [AppTheme.cardDecoration] so every card shares the same radius,
/// hairline border and soft elevation in both light and dark themes.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;
  final bool elevated;
  final Color? borderColor;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.onTap,
    this.color,
    this.radius = AppRadius.lg,
    this.elevated = true,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    final decoration = AppTheme.cardDecoration(
      context,
      color: color,
      radius: radius,
      elevated: elevated,
      borderColor: borderColor,
    );

    if (onTap == null) {
      return Container(
        padding: padding,
        decoration: decoration,
        child: child,
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          padding: padding,
          decoration: decoration,
          child: child,
        ),
      ),
    );
  }
}
