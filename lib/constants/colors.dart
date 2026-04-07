import 'package:flutter/material.dart';

enum PicstouchColorPreset { ember, bloom, tide, haze }

const PicstouchColorPreset defaultColorPreset = PicstouchColorPreset.tide;
const String defaultColorPresetName = "tide";

// Primary palette aligned to the new blue-first direction
const Color picstouchPrimary = Color(0xFF1888FF); // primary active color
const Color picstouchPrimaryDark = Color(0xFF0F6CD0);
const Color picstouchSecondary = Color(0xFF5BB2FF);
const Color picstouchTertiary = Color(0xFF9ED3FF);
const Color picstouchNeutralSurface = Color(0xFFF5F8FF);
const Color picstouchNeutralOnSurface = Color(0xFF0F1720);
const Color whiteOpacity75 = Color.fromARGB((0.75 * 255) ~/ 1, 255, 255, 255);
const Color red400 = Color(0xFFEF5350);
const Color grey200 = Color(0xFFEEEEEE);
