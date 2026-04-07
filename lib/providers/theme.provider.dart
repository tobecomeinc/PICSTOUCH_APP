import 'package:hooks_riverpod/hooks_riverpod.dart';

import 'package:picstouch_mobile/constants/colors.dart';
import 'package:picstouch_mobile/theme/color_scheme.dart';
import 'package:picstouch_mobile/theme/dynamic_theme.dart';
import 'package:picstouch_mobile/theme/theme_data.dart';
import 'package:picstouch_mobile/providers/app_settings.provider.dart';
import 'package:picstouch_mobile/services/app_settings.service.dart';
import 'package:picstouch_mobile/utils/debug_print.dart';

final picstouchThemePresetProvider = StateProvider<PicstouchColorPreset>((ref) {
  final appSettingsProvider = ref.watch(appSettingsServiceProvider);
  final primaryColorPreset = appSettingsProvider.getSetting(AppSettingsEnum.primaryColor);

  dPrint(() => "Current theme preset $primaryColorPreset");

  try {
    return PicstouchColorPreset.values.firstWhere((e) => e.name == primaryColorPreset);
  } catch (e) {
    dPrint(() => "Theme preset $primaryColorPreset not found. Applying default preset.");
    appSettingsProvider.setSetting(AppSettingsEnum.primaryColor, defaultColorPresetName);
    return defaultColorPreset;
  }
});

final dynamicThemeSettingProvider = StateProvider<bool>((ref) {
  return ref.watch(appSettingsServiceProvider).getSetting(AppSettingsEnum.dynamicTheme);
});

final colorfulInterfaceSettingProvider = StateProvider<bool>((ref) {
  return ref.watch(appSettingsServiceProvider).getSetting(AppSettingsEnum.colorfulInterface);
});

// Provider for current selected theme
final picstouchThemeProvider = StateProvider<PicstouchTheme>((ref) {
  final primaryColorPreset = ref.read(picstouchThemePresetProvider);
  final useSystemColor = ref.watch(dynamicThemeSettingProvider);
  final useColorfulInterface = ref.watch(colorfulInterfaceSettingProvider);
  final PicstouchTheme? dynamicTheme = DynamicTheme.theme;
  final currentTheme = (useSystemColor && dynamicTheme != null) ? dynamicTheme : primaryColorPreset.themeOfPreset;

  return useColorfulInterface ? currentTheme : decolorizeSurfaces(theme: currentTheme);
});
