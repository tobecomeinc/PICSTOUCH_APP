import 'package:flutter/material.dart';
import 'package:picstouch_mobile/constants/colors.dart';

class PicstouchPalette {
  static const Color primary = picstouchPrimary;
  static const Color primaryDark = picstouchPrimaryDark;
  static const Color secondary = picstouchSecondary;
  static const Color textPrimary = Color(0xFF222222);
  static const Color textSecondary = Color(0xFF424242);
  static const Color textMuted = Color(0xFF767676);
  static const Color border = Color(0xFFE3E3E3);
  static const Color divider = Color(0xFFEEEEEE);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceMuted = Color(0xFFF7F8F9);
  static const Color neutral = Color(0xFF999999);
  static const Color highlight = Color(0xFF86CBFF);
  static const Color backdrop = Color(0xFFF2F8FF);

  static LinearGradient heroGradient({double opacity = 1.0}) => LinearGradient(
        colors: [
          primary.withOpacity(opacity),
          primary.withOpacity(opacity * 0.9),
          secondary.withOpacity(opacity * 0.85),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static BoxDecoration heroCard({double radius = 32, double blur = 32}) => BoxDecoration(
        gradient: heroGradient(),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(color: primary.withOpacity(0.2), blurRadius: blur, offset: const Offset(0, 18)),
        ],
      );

  static BoxDecoration softSurface({
    double radius = 24,
    Color? color,
    double borderOpacity = 0.08,
    bool elevated = true,
  }) =>
      BoxDecoration(
        color: color ?? surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border.withOpacity(borderOpacity)),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: neutral.withOpacity(0.08),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ]
            : null,
      );

  static BoxDecoration pillSurface({
    Color? color,
    double radius = 20,
    double borderOpacity = 0.12,
  }) =>
      BoxDecoration(
        color: color ?? surfaceMuted,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border.withOpacity(borderOpacity)),
      );
}
