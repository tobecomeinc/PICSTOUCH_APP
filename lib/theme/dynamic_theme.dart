import 'package:flutter/material.dart';
import 'package:dynamic_color/dynamic_color.dart';

import 'package:picstouch_mobile/theme/theme_data.dart';
import 'package:picstouch_mobile/utils/debug_print.dart';

abstract final class DynamicTheme {
  const DynamicTheme._();

  static PicstouchTheme? _theme;
  // Method to fetch dynamic system colors
  static Future<void> fetchSystemPalette() async {
    try {
      final corePalette = await DynamicColorPlugin.getCorePalette();
      if (corePalette != null) {
        final primaryColor = corePalette.toColorScheme().primary;
        dPrint(() => 'dynamic_color: Core palette detected.');

        // Some palettes do not generate surface container colors accurately,
        // so we regenerate all colors using the primary color
        _theme = PicstouchTheme(
          light: ColorScheme.fromSeed(seedColor: primaryColor, brightness: Brightness.light),
          dark: ColorScheme.fromSeed(seedColor: primaryColor, brightness: Brightness.dark),
        );
      }
    } catch (error) {
      dPrint(() => 'dynamic_color: Failed to obtain core palette: $error');
    }
  }

  static PicstouchTheme? get theme => _theme;
  static bool get isAvailable => _theme != null;
}
