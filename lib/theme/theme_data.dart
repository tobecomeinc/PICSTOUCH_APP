import 'package:flutter/material.dart';

import 'package:picstouch_mobile/constants/locales.dart';
import 'package:picstouch_mobile/extensions/theme_extensions.dart';

class PicstouchTheme {
  final ColorScheme light;
  final ColorScheme dark;

  const PicstouchTheme({required this.light, required this.dark});
}

ThemeData getThemeData({required ColorScheme colorScheme, required Locale locale}) {
  final normalizedScheme = colorScheme.copyWith(
    background: Colors.white,
    surface: Colors.white,
    surfaceBright: Colors.white,
    surfaceDim: const Color(0xFFF4F4F4),
    surfaceContainerLowest: Colors.white,
    surfaceContainerLow: const Color(0xFFF8F8F8),
    surfaceContainer: const Color(0xFFF3F3F3),
    surfaceContainerHigh: const Color(0xFFEDEDED),
    surfaceContainerHighest: const Color(0xFFE6E6E6),
    onSurface: Colors.black87,
  );
  final isDark = colorScheme.brightness == Brightness.dark;
  final baseTextTheme = ThemeData(brightness: colorScheme.brightness, useMaterial3: true).textTheme;

  return ThemeData(
    useMaterial3: true,
    brightness: colorScheme.brightness,
    colorScheme: normalizedScheme,
    primaryColor: normalizedScheme.primary,
    scaffoldBackgroundColor: Colors.white,
    splashColor: normalizedScheme.primary.withValues(alpha: 0.12),
    highlightColor: normalizedScheme.secondary.withValues(alpha: 0.08),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: normalizedScheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
    ),
    fontFamily: _getFontFamilyFromLocale(locale),
    snackBarTheme: SnackBarThemeData(
      contentTextStyle: TextStyle(
        fontFamily: _getFontFamilyFromLocale(locale),
        color: normalizedScheme.onPrimary,
        fontWeight: FontWeight.w600,
      ),
      backgroundColor: normalizedScheme.primary,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    appBarTheme: AppBarTheme(
      titleTextStyle: baseTextTheme.titleLarge?.copyWith(
        fontFamily: _getFontFamilyFromLocale(locale),
        fontWeight: FontWeight.w700,
        color: normalizedScheme.onSurface,
        letterSpacing: -0.3,
      ),
      backgroundColor: Colors.transparent,
      foregroundColor: normalizedScheme.onSurface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    textTheme: baseTextTheme.copyWith(
      displayLarge: baseTextTheme.displayLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.6),
      displayMedium: baseTextTheme.displayMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.4),
      displaySmall: baseTextTheme.displaySmall?.copyWith(fontWeight: FontWeight.w600),
      titleLarge: baseTextTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, letterSpacing: -0.2),
      titleMedium: baseTextTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
      titleSmall: baseTextTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      bodyLarge: baseTextTheme.bodyLarge?.copyWith(height: 1.4),
      bodyMedium: baseTextTheme.bodyMedium?.copyWith(height: 1.5),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: normalizedScheme.primary,
        foregroundColor: normalizedScheme.onPrimary,
        elevation: 0,
        textStyle: baseTextTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600, letterSpacing: 0.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: baseTextTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
    ),
    chipTheme: ChipThemeData(
      side: BorderSide.none,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      labelStyle: baseTextTheme.labelMedium,
      backgroundColor: normalizedScheme.surfaceContainerHigh,
      selectedColor: normalizedScheme.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    sliderTheme: SliderThemeData(
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
      trackHeight: 4.0,
      activeTrackColor: normalizedScheme.primary,
      inactiveTrackColor: normalizedScheme.primary.withValues(alpha: 0.25),
    ),
    bottomNavigationBarTheme: BottomNavigationBarThemeData(
      type: BottomNavigationBarType.fixed,
      backgroundColor: isDark ? normalizedScheme.surfaceContainer : normalizedScheme.surface,
      selectedItemColor: normalizedScheme.primary,
      unselectedItemColor: normalizedScheme.onSurfaceVariant,
      showUnselectedLabels: false,
    ),
    popupMenuTheme: PopupMenuThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: normalizedScheme.surfaceContainer,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: isDark ? normalizedScheme.surfaceContainer : normalizedScheme.surface,
      labelTextStyle: WidgetStatePropertyAll(baseTextTheme.labelSmall?.copyWith(fontWeight: FontWeight.w600)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: normalizedScheme.surfaceContainerHighest,
      focusedBorder: OutlineInputBorder(
        borderSide: BorderSide(color: normalizedScheme.primary),
        borderRadius: const BorderRadius.all(Radius.circular(18)),
      ),
      enabledBorder: OutlineInputBorder(
        borderSide: BorderSide(color: normalizedScheme.outlineVariant),
        borderRadius: const BorderRadius.all(Radius.circular(18)),
      ),
      labelStyle: TextStyle(color: normalizedScheme.onSurfaceVariant),
      hintStyle: baseTextTheme.bodyMedium?.copyWith(color: normalizedScheme.onSurfaceVariant),
    ),
    textSelectionTheme: TextSelectionThemeData(cursorColor: normalizedScheme.primary),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: const MenuStyle(
        shape: WidgetStatePropertyAll<OutlinedBorder>(
          RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(18))),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: normalizedScheme.primary)),
        enabledBorder: OutlineInputBorder(
          borderSide: BorderSide(color: normalizedScheme.outlineVariant.withValues(alpha: 0.8)),
          borderRadius: const BorderRadius.all(Radius.circular(18)),
        ),
        labelStyle: TextStyle(color: normalizedScheme.primary),
        hintStyle: const TextStyle(fontSize: 14.0, fontWeight: FontWeight.normal),
      ),
    ),
    cardTheme: CardThemeData(
      color: normalizedScheme.surfaceContainerHigh,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: normalizedScheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: normalizedScheme.primary,
      // ignore: deprecated_member_use
      year2023: false,
      linearTrackColor: normalizedScheme.primary.withValues(alpha: 0.18),
      circularTrackColor: normalizedScheme.primary.withValues(alpha: 0.18),
      trackGap: 3,
    ),
  );
}

// This method replaces all surface shades in ImmichTheme to a static ones
// as we are creating the colorscheme through seedColor the default surfaces are
// tinted with primary color
PicstouchTheme decolorizeSurfaces({required PicstouchTheme theme}) {
  return PicstouchTheme(
    light: theme.light.copyWith(
      surface: const Color(0xFFF5F8FF),
      onSurface: const Color(0xFF0F1720),
      surfaceContainerLowest: const Color(0xFFFFFFFF),
      surfaceContainerLow: const Color(0xFFEEF3FF),
      surfaceContainer: const Color(0xFFE1EBFF),
      surfaceContainerHigh: const Color(0xFFD3E2FF),
      surfaceContainerHighest: const Color(0xFFC4D7FF),
      surfaceDim: const Color(0xFFB7CCFF),
      surfaceBright: const Color(0xFFFDFEFF),
      onSurfaceVariant: const Color(0xFF4B5563),
      inverseSurface: const Color(0xFF0B1220),
      onInverseSurface: const Color(0xFFE8F1FF),
    ),
    dark: theme.dark.copyWith(
      surface: const Color(0xFF0D1726),
      onSurface: const Color(0xFFE6F0FF),
      surfaceContainerLowest: const Color(0xFF070D16),
      surfaceContainerLow: const Color(0xFF0A101B),
      surfaceContainer: const Color(0xFF0F1825),
      surfaceContainerHigh: const Color(0xFF142033),
      surfaceContainerHighest: const Color(0xFF1B2940),
      surfaceDim: const Color(0xFF0A1220),
      surfaceBright: const Color(0xFF1F3049),
      onSurfaceVariant: const Color(0xFF9FB3D6),
      inverseSurface: const Color(0xFFE6F0FF),
      onInverseSurface: const Color(0xFF0A101B),
    ),
  );
}

String? _getFontFamilyFromLocale(Locale locale) {
  if (localesNotSupportedByOverpass.contains(locale)) {
    return null;
  }
  return 'Pretendard';
}
