import 'package:flutter/material.dart';

/// Unified CropBook design system.
///
/// A calm, green-and-white agricultural palette with soft neutral surfaces,
/// restrained elevation and a Material 3 type scale. Light and dark schemes
/// share the same tokens so every screen stays consistent.
abstract final class AppColors {
  static const Color primary = Color(0xFF1E6B3A);
  static const Color primaryDark = Color(0xFF124727);
  static const Color primaryLight = Color(0xFFE7F4EA);
  static const Color accent = Color(0xFF6FA83C);

  static const Color background = Color(0xFFF4F7F2);
  static const Color surface = Colors.white;
  static const Color surfaceAlt = Color(0xFFEFF4ED);
  static const Color border = Color(0xFFE0E8DE);

  static const Color ink = Color(0xFF16261B);
  static const Color secondaryText = Color(0xFF5A6C5E);
  static const Color hint = Color(0xFF8A9A8C);

  static const Color amber = Color(0xFFC77A00);
  static const Color amberSoft = Color(0xFFFFF3DF);
  static const Color red = Color(0xFFC93636);
  static const Color redSoft = Color(0xFFFDECEC);
  static const Color blue = Color(0xFF1A6FA8);
  static const Color blueSoft = Color(0xFFE8F3FB);
  static const Color greenSoft = Color(0xFFE7F4EA);

  static const Color darkBackground = Color(0xFF0F1711);
  static const Color darkSurface = Color(0xFF18231A);
  static const Color darkSurfaceAlt = Color(0xFF202F23);
  static const Color darkBorder = Color(0xFF2C3D2F);
  static const Color darkPrimary = Color(0xFF6CCB8B);
  static const Color darkInk = Color(0xFFEDF4EB);
  static const Color darkSecondaryText = Color(0xFFB0C0B2);
  static const Color darkHint = Color(0xFF839586);
}

/// Spacing and shape scale shared by every screen.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
}

abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

class AppTheme {
  // ----- Brand colours (kept as aliases for existing callers) -----
  static const Color primary = AppColors.primary;
  static const Color darkGreen = AppColors.primaryDark;
  static const Color lightGreen = AppColors.primaryLight;
  static const Color background = AppColors.background;
  static const Color amber = AppColors.amber;
  static const Color red = AppColors.red;
  static const Color blue = AppColors.blue;
  static const Color ink = AppColors.ink;

  static const Color darkBackground = AppColors.darkBackground;
  static const Color darkSurface = AppColors.darkSurface;

  static const double radius = AppRadius.lg;

  static final ThemeData light = _build(Brightness.light);
  static final ThemeData dark = _build(Brightness.dark);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color textPrimary(BuildContext context) =>
      isDark(context) ? AppColors.darkInk : AppColors.ink;

  static Color textSecondary(BuildContext context) =>
      isDark(context) ? AppColors.darkSecondaryText : AppColors.secondaryText;

  static Color textHint(BuildContext context) =>
      isDark(context) ? AppColors.darkHint : AppColors.hint;

  static Color surface(BuildContext context) =>
      isDark(context) ? AppColors.darkSurface : AppColors.surface;

  static Color surfaceAlt(BuildContext context) =>
      isDark(context) ? AppColors.darkSurfaceAlt : AppColors.surfaceAlt;

  static Color cardBorder(BuildContext context) =>
      isDark(context) ? AppColors.darkBorder : AppColors.border;

  static Color softAccent(BuildContext context, Color accent) {
    if (isDark(context)) return accent.withValues(alpha: 0.20);
    if (accent == AppColors.primaryLight) return AppColors.primaryLight;
    if (accent == AppColors.amber) return AppColors.amberSoft;
    if (accent == AppColors.red) return AppColors.redSoft;
    if (accent == AppColors.blue) return AppColors.blueSoft;
    return accent.withValues(alpha: 0.12);
  }

  static Color onSoftAccent(BuildContext context) =>
      isDark(context) ? AppColors.darkPrimary : AppColors.primaryDark;

  static Color shadowColor(BuildContext context) =>
      isDark(context)
          ? Colors.black.withValues(alpha: 0.32)
          : const Color(0x121E331C);

  /// Standard card decoration with a hairline border and soft elevation.
  static BoxDecoration cardDecoration(
    BuildContext context, {
    Color? color,
    double radius = AppRadius.lg,
    bool elevated = true,
    Color? borderColor,
  }) {
    return BoxDecoration(
      color: color ?? surface(context),
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: borderColor ?? cardBorder(context),
        width: 0.8,
      ),
      boxShadow: elevated
          ? [
              BoxShadow(
                color: shadowColor(context),
                offset: const Offset(0, 2),
                blurRadius: 10,
              ),
            ]
          : null,
    );
  }

  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final bg = dark ? AppColors.darkBackground : AppColors.background;
    const card = AppColors.surface;
    final inputFill = dark ? AppColors.darkSurfaceAlt : const Color(0xFFF7FAF5);
    final border = dark ? AppColors.darkBorder : AppColors.border;
    final onPrimary = dark ? AppColors.darkInk : Colors.white;
    final primary = dark ? AppColors.darkPrimary : AppColors.primary;
    final text = dark ? AppColors.darkInk : AppColors.ink;
    final secondary = dark ? AppColors.darkSecondaryText : AppColors.secondaryText;
    final cardColor = dark ? AppColors.darkSurface : card;

    final colorScheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: brightness,
      surface: bg,
    ).copyWith(
      primary: primary,
      onPrimary: onPrimary,
      primaryContainer: dark
          ? AppColors.primaryDark
          : AppColors.primaryLight,
      onPrimaryContainer: dark ? AppColors.darkInk : AppColors.primaryDark,
      secondary: AppColors.accent,
      onSecondary: dark ? AppColors.darkInk : Colors.white,
      surface: cardColor,
      onSurface: text,
      surfaceContainerLowest: cardColor,
      surfaceContainerLow: bg,
      surfaceContainerHigh: dark
          ? AppColors.darkSurfaceAlt
          : AppColors.surfaceAlt,
      surfaceTint: Colors.transparent,
      outline: border,
      outlineVariant: border,
      error: AppColors.red,
      onError: Colors.white,
    );

    final textTheme = TextTheme(
      displaySmall: TextStyle(
        fontSize: 28,
        height: 1.2,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: text,
      ),
      headlineSmall: TextStyle(
        fontSize: 22,
        height: 1.25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: text,
      ),
      titleLarge: TextStyle(
        fontSize: 19,
        height: 1.3,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: text,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        height: 1.35,
        fontWeight: FontWeight.w700,
        color: text,
      ),
      titleSmall: TextStyle(
        fontSize: 14,
        height: 1.35,
        fontWeight: FontWeight.w700,
        color: text,
      ),
      bodyLarge: TextStyle(fontSize: 15, height: 1.45, color: text),
      bodyMedium: TextStyle(fontSize: 13.5, height: 1.45, color: text),
      bodySmall: TextStyle(fontSize: 12, height: 1.4, color: secondary),
      labelLarge: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: text,
      ),
      labelMedium: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: secondary,
      ),
      labelSmall: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: secondary,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: bg,
      fontFamily: 'Roboto',
      textTheme: textTheme,
      visualDensity: VisualDensity.standard,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: AppBarTheme(
        backgroundColor: cardColor,
        foregroundColor: text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        shape: Border(bottom: BorderSide(color: border, width: 0.8)),
        iconTheme: IconThemeData(color: text, size: 24),
        actionsIconTheme: IconThemeData(color: text, size: 24),
        titleTextStyle: textTheme.titleLarge,
        toolbarHeight: 60,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: BorderSide(color: border, width: 0.8),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          surfaceTintColor: Colors.transparent,
          minimumSize: const Size(double.infinity, 52),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          elevation: 0,
          shadowColor: Colors.transparent,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primary,
          minimumSize: const Size(double.infinity, 50),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primary,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          textStyle: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: primary,
        foregroundColor: onPrimary,
        elevation: 2,
        focusElevation: 4,
        hoverElevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        extendedTextStyle: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFill,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        labelStyle: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: secondary,
        ),
        floatingLabelStyle: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: primary,
        ),
        hintStyle: TextStyle(
          fontSize: 13.5,
          color: dark ? AppColors.darkHint : AppColors.hint,
        ),
        prefixIconColor: primary,
        suffixIconColor: secondary,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: primary, width: 1.8),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.red),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: const BorderSide(color: AppColors.red, width: 1.8),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 70,
        indicatorColor: dark
            ? AppColors.primaryDark
            : AppColors.primaryLight,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
              fontSize: 11,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
              color: states.contains(WidgetState.selected)
                  ? primary
                  : secondary,
            )),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? primary
                  : secondary,
              size: 24,
            )),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
        ),
        titleTextStyle: textTheme.titleMedium,
        contentTextStyle: textTheme.bodyMedium,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: border,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.xl),
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: dark ? AppColors.darkSurfaceAlt : AppColors.ink,
        contentTextStyle: const TextStyle(
          fontSize: 13.5,
          color: Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: border,
        thickness: 0.8,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        titleTextStyle: textTheme.titleSmall,
        subtitleTextStyle: textTheme.bodySmall,
        iconColor: primary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: dark
            ? AppColors.darkSurfaceAlt
            : AppColors.primaryLight,
        selectedColor: AppColors.primary,
        side: BorderSide(color: border),
        labelStyle: textTheme.labelMedium,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: primary,
        linearTrackColor: dark ? AppColors.darkSurfaceAlt : AppColors.surfaceAlt,
        circularTrackColor: dark ? AppColors.darkSurfaceAlt : AppColors.surfaceAlt,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? onPrimary : null),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected)
                ? primary.withValues(alpha: 0.55)
                : null),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? primary : null),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
        ),
      ),
      radioTheme: RadioThemeData(
        fillColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? primary : null),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: border),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: dark ? AppColors.darkSurfaceAlt : AppColors.ink,
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        textStyle: const TextStyle(fontSize: 12, color: Colors.white),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: primary,
        selectionColor: primary.withValues(alpha: 0.25),
        selectionHandleColor: primary,
      ),
    );
  }
}
