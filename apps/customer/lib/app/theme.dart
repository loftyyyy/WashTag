import 'package:flutter/material.dart';

class AppColors {
  static const background = Color(0xFFF7FAFA);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF0F2A2E);
  static const muted = Color(0xFF4B6469);
  static const border = Color(0xFFD9E6E8);
  static const inputBorder = Color(0xFFC5D6D8);
  static const accent = Color(0xFF0E7C86);
  static const accentSoft = Color(0xFFE3F2F3);
  static const accentText = Color(0xFF0A5F67);
  static const warningSurface = Color(0xFFFDEBD3);
  static const warningText = Color(0xFF8A4A06);
  static const lowStock = Color(0xFFB45309);
  static const danger = Color(0xFFB3261E);
  static const primaryAction = Color(0xFF005C55);
  static const primaryActionHover = Color(0xFF0F766E);
  static const trackingTopBar = Color(0xFFF7FAF8);
  static const secondaryHover = Color(0xFFE6F4F1);
  static const secondaryBorder = Color(0xFFBDC9C6);
  static const successSurface = Color(0xFFE6F4EC);
  static const successText = Color(0xFF1E6B43);
  static const successDot = Color(0xFF1E8B5A);
}

/// Outfit carries the brand hierarchy; Inter stays on body copy for legibility.
class AppFonts {
  static const display = 'Outfit';
  static const body = 'Inter';
  static const metric = 'Manrope';
  static const card = 'HankenGrotesk';
  static const code = 'SourceCodePro';
  static const fallback = ['Roboto', 'Arial'];
}

class AppTypography {
  static TextStyle metric(
    BuildContext context, {
    double size = 28,
    FontWeight weight = FontWeight.w700,
    Color? color,
  }) => (Theme.of(context).textTheme.headlineMedium ?? const TextStyle())
      .copyWith(
        fontFamily: AppFonts.metric,
        fontFamilyFallback: AppFonts.fallback,
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: 1.1,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle orderId(
    BuildContext context, {
    double size = 14,
    Color? color,
  }) => (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(
    fontFamily: AppFonts.code,
    fontFamilyFallback: AppFonts.fallback,
    fontSize: size,
    fontWeight: FontWeight.w600,
    color: color,
    height: 1.2,
    letterSpacing: 0,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static TextStyle ui(
    BuildContext context, {
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color? color,
    double height = 1.4,
  }) => (Theme.of(context).textTheme.bodyMedium ?? const TextStyle()).copyWith(
    fontFamily: AppFonts.card,
    fontFamilyFallback: AppFonts.fallback,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}

TextTheme buildAppTextTheme(TextTheme base) {
  TextStyle? display(
    TextStyle? style, {
    required double size,
    FontWeight weight = FontWeight.w600,
    double spacing = -0.5,
    double height = 1.15,
  }) => style?.copyWith(
    fontFamily: AppFonts.display,
    fontSize: size,
    fontWeight: weight,
    letterSpacing: spacing,
    height: height,
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  TextStyle? body(
    TextStyle? style, {
    required double size,
    FontWeight weight = FontWeight.w400,
    double height = 1.45,
    double spacing = 0,
  }) => style?.copyWith(
    fontFamily: AppFonts.body,
    fontSize: size,
    fontWeight: weight,
    height: height,
    letterSpacing: spacing,
  );

  return base.copyWith(
    displaySmall: display(base.displaySmall, size: 40, spacing: -1),
    headlineMedium: display(base.headlineMedium, size: 32, spacing: -0.8),
    headlineSmall: display(base.headlineSmall, size: 26, spacing: -0.5),
    titleLarge: display(base.titleLarge, size: 22, spacing: -0.3, height: 1.2),
    titleMedium: display(
      base.titleMedium,
      size: 17,
      spacing: -0.1,
      height: 1.3,
    ),
    titleSmall: body(base.titleSmall, size: 15, weight: FontWeight.w600),
    bodyLarge: body(base.bodyLarge, size: 16, height: 1.5),
    bodyMedium: body(base.bodyMedium, size: 14),
    bodySmall: body(base.bodySmall, size: 12.5, height: 1.4),
    labelLarge: body(
      base.labelLarge,
      size: 14,
      weight: FontWeight.w600,
      spacing: 0.1,
    ),
    labelMedium: body(
      base.labelMedium,
      size: 12.5,
      weight: FontWeight.w600,
      spacing: 0.2,
    ),
    labelSmall: body(
      base.labelSmall,
      size: 11,
      weight: FontWeight.w600,
      spacing: 0.3,
    ),
  );
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme.light(
    primary: AppColors.accent,
    onPrimary: Colors.white,
    secondary: AppColors.accent,
    onSecondary: Colors.white,
    surface: AppColors.surface,
    onSurface: AppColors.ink,
    error: AppColors.danger,
    onError: Colors.white,
    outline: AppColors.border,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    fontFamily: AppFonts.body,
  );
  final textTheme = buildAppTextTheme(base.textTheme)
      .apply(bodyColor: AppColors.ink, displayColor: AppColors.ink);

  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      iconTheme: const IconThemeData(color: AppColors.ink),
      titleTextStyle: textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
        color: AppColors.ink,
      ),
    ),
    cardTheme: CardThemeData(
      color: AppColors.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      hintStyle: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
      labelStyle: textTheme.bodyMedium?.copyWith(color: AppColors.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.danger, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return AppColors.primaryAction.withValues(alpha: 0.38);
          }
          if (states.contains(WidgetState.hovered) ||
              states.contains(WidgetState.pressed) ||
              states.contains(WidgetState.focused)) {
            return AppColors.primaryActionHover;
          }
          return AppColors.primaryAction;
        }),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? Colors.white.withValues(alpha: 0.7)
              : Colors.white,
        ),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        minimumSize: const WidgetStatePropertyAll(Size(0, 52)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        textStyle: WidgetStatePropertyAll(
          textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.accent,
        minimumSize: const Size(0, 52),
        side: const BorderSide(color: AppColors.accent),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.accent,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accent,
        minimumSize: const Size(44, 44),
        textStyle: textTheme.labelLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: AppColors.accent,
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      backgroundColor: AppColors.surface,
      selectedItemColor: AppColors.accent,
      unselectedItemColor: AppColors.muted,
      selectedLabelStyle: textTheme.labelMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      unselectedLabelStyle: textTheme.labelMedium,
      elevation: 0,
      type: BottomNavigationBarType.fixed,
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.accent
            : Colors.transparent,
      ),
      side: const BorderSide(color: AppColors.inputBorder, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.accentSoft,
      side: const BorderSide(color: AppColors.border),
      labelStyle: textTheme.bodyMedium,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.ink,
      contentTextStyle: textTheme.bodyMedium?.copyWith(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
    ),
  );
}
