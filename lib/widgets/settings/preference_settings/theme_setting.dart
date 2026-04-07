import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/providers/theme.provider.dart';
import 'package:picstouch_mobile/services/app_settings.service.dart';
import 'package:picstouch_mobile/widgets/settings/preference_settings/primary_color_setting.dart';
import 'package:picstouch_mobile/widgets/settings/settings_sub_title.dart';
import 'package:picstouch_mobile/widgets/settings/settings_switch_list_tile.dart';
import 'package:picstouch_mobile/utils/hooks/app_settings_update_hook.dart';

class ThemeSetting extends HookConsumerWidget {
  const ThemeSetting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final applyThemeToBackgroundSetting = useAppSettingsState(AppSettingsEnum.colorfulInterface);
    final applyThemeToBackgroundProvider = useValueNotifier(ref.read(colorfulInterfaceSettingProvider));

    useValueChanged(
      applyThemeToBackgroundSetting.value,
      (_, __) => applyThemeToBackgroundProvider.value = applyThemeToBackgroundSetting.value,
    );

    void onSurfaceColorSettingChange(bool useColorfulInterface) {
      applyThemeToBackgroundSetting.value = useColorfulInterface;
      ref.watch(colorfulInterfaceSettingProvider.notifier).state = useColorfulInterface;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsSubTitle(title: "theme".tr()),
        Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.colorScheme.outlineVariant.withOpacity(0.4)),
          ),
          child: Text(
            '현재 버전은 라이트 테마만 지원합니다. 시스템 다크 모드 설정과 관계없이 밝은 톤으로 표시돼요.',
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
        const PrimaryColorSetting(),
        SettingsSwitchListTile(
          valueNotifier: applyThemeToBackgroundProvider,
          title: "theme_setting_colorful_interface_title".tr(),
          subtitle: 'theme_setting_colorful_interface_subtitle'.tr(),
          onChanged: onSurfaceColorSettingChange,
        ),
      ],
    );
  }
}
