import 'package:flutter/material.dart';
import 'package:picstouch_mobile/constants/colors.dart';
import 'package:picstouch_mobile/theme/theme_data.dart';

final Map<PicstouchColorPreset, PicstouchTheme> _themePresets = {
  PicstouchColorPreset.ember: PicstouchTheme(
    light: ColorScheme.fromSeed(
      seedColor: picstouchPrimary,
      brightness: Brightness.light,
    ).copyWith(
      primary: picstouchPrimary,
      secondary: picstouchSecondary,
      tertiary: picstouchTertiary,
      surface: picstouchNeutralSurface,
      surfaceContainerHighest: Colors.white,
      onSurface: picstouchNeutralOnSurface,
    ),
    dark: ColorScheme.fromSeed(
      seedColor: picstouchPrimaryDark,
      brightness: Brightness.dark,
    ).copyWith(
      primary: picstouchPrimaryDark,
      secondary: picstouchSecondary,
      tertiary: picstouchTertiary,
    ),
  ),
  PicstouchColorPreset.bloom: PicstouchTheme(
    light: ColorScheme.fromSeed(
      seedColor: const Color(0xFFFF7E7E),
      brightness: Brightness.light,
    ),
    dark: ColorScheme.fromSeed(
      seedColor: const Color(0xFFF36B8A),
      brightness: Brightness.dark,
    ),
  ),
  PicstouchColorPreset.tide: PicstouchTheme(
    light: ColorScheme.fromSeed(
      seedColor: const Color(0xFF3FA9F5),
      brightness: Brightness.light,
    ),
    dark: ColorScheme.fromSeed(
      seedColor: const Color(0xFF33A5C6),
      brightness: Brightness.dark,
    ),
  ),
  PicstouchColorPreset.haze: PicstouchTheme(
    light: ColorScheme.fromSeed(
      seedColor: const Color(0xFF6C7A89),
      brightness: Brightness.light,
      dynamicSchemeVariant: DynamicSchemeVariant.neutral,
    ),
    dark: ColorScheme.fromSeed(
      seedColor: const Color(0xFF9BA8B4),
      brightness: Brightness.dark,
      dynamicSchemeVariant: DynamicSchemeVariant.neutral,
    ),
  ),
};

extension PicstouchColorModeExtension on PicstouchColorPreset {
  PicstouchTheme get themeOfPreset => _themePresets[this]!;
}
