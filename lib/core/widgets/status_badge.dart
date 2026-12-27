import 'package:flutter/material.dart';

import '../../app/app_theme.dart';

/// Compact tone-coloured label used for status, category and confidence chips.
enum AppTone { green, amber, red, blue, neutral }

class StatusBadge extends StatelessWidget {
  final String label;
  final AppTone tone;
  final IconData? icon;

  const StatusBadge({
    super.key,
    required this.label,
    this.tone = AppTone.green,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final accent = switch (tone) {
      AppTone.green => AppTheme.primary,
      AppTone.amber => AppTheme.amber,
      AppTone.red => AppTheme.red,
      AppTone.blue => AppTheme.blue,
      AppTone.neutral => AppTheme.textSecondary(context),
    };
    final bg = AppTheme.isDark(context)
        ? accent.withValues(alpha: 0.20)
        : switch (tone) {
            AppTone.green => AppColors.primaryLight,
            AppTone.amber => AppColors.amberSoft,
            AppTone.red => AppColors.redSoft,
            AppTone.blue => AppColors.blueSoft,
            AppTone.neutral => AppColors.surfaceAlt,
          };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: accent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
