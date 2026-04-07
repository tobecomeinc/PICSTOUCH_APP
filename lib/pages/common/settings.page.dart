import 'dart:math';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart' hide Store;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/extensions/theme_extensions.dart';
import 'package:picstouch_mobile/models/backup/backup_state.model.dart';
import 'package:picstouch_mobile/models/server_info/server_info.model.dart';
import 'package:picstouch_mobile/providers/asset.provider.dart';
import 'package:picstouch_mobile/providers/auth.provider.dart';
import 'package:picstouch_mobile/providers/backup/backup.provider.dart';
import 'package:picstouch_mobile/providers/backup/manual_upload.provider.dart';
import 'package:picstouch_mobile/providers/connection_status.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/readonly_mode.provider.dart';
import 'package:picstouch_mobile/providers/locale_provider.dart';
import 'package:picstouch_mobile/providers/server_info.provider.dart';
import 'package:picstouch_mobile/providers/upload_profile_image.provider.dart';
import 'package:picstouch_mobile/providers/user.provider.dart';
import 'package:picstouch_mobile/providers/websocket.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/services/server_discovery.service.dart';
import 'package:picstouch_mobile/utils/bytes_units.dart';
import 'package:picstouch_mobile/utils/url_helper.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/widgets/common/confirm_dialog.dart';
import 'package:picstouch_mobile/widgets/common/immich_loading_indicator.dart';
import 'package:picstouch_mobile/widgets/common/immich_logo.dart';
import 'package:picstouch_mobile/widgets/common/immich_toast.dart';
import 'package:picstouch_mobile/widgets/common/user_circle_avatar.dart';
import 'package:picstouch_mobile/widgets/settings/asset_list_settings/asset_list_settings.dart';
import 'package:picstouch_mobile/widgets/settings/backup_settings/backup_settings.dart';
import 'package:picstouch_mobile/widgets/settings/backup_settings/drift_backup_settings.dart';
import 'package:picstouch_mobile/widgets/settings/language_settings.dart';
import 'package:picstouch_mobile/widgets/settings/notification_setting.dart';
import 'package:picstouch_mobile/widgets/settings/preference_settings/preference_setting.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:picstouch_mobile/theme/picstouch_palette.dart';
import 'package:picstouch_mobile/theme/text_styles.dart';

import '../../models/server_info/server_version.model.dart';

String _formatVersion(ServerVersion version) =>
    version.major > 0 ? '${version.major}.${version.minor}.${version.patch}' : '--';

enum SettingSection {
  backup('backup', Icons.cloud_upload_outlined, "backup_settings_subtitle"),
  languages('language', Icons.language, "setting_languages_subtitle"),
  notifications('notifications', Icons.notifications_none_rounded, "setting_notifications_subtitle"),
  timeline('asset_list_settings_title', Icons.auto_awesome_mosaic_outlined, "asset_list_settings_subtitle");

  final String title;
  final String subtitle;
  final IconData icon;

  Widget get widget => switch (this) {
    SettingSection.backup =>
      Store.tryGet(StoreKey.betaTimeline) ?? false ? const DriftBackupSettings() : const BackupSettings(),
    SettingSection.languages => const LanguageSettings(),
    SettingSection.notifications => const NotificationSetting(),
    SettingSection.timeline => const AssetListSettings(),
  };

  const SettingSection(this.title, this.icon, this.subtitle);
}

@RoutePage()
class SettingsPage extends HookConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    context.locale;
    useEffect(() {
      ref.read(currentUserProvider.notifier).refresh();
      ref.read(backupProvider.notifier).updateDiskInfo();
      return null;
    }, const []);

    final sections = SettingSection.values.where((s) => s != SettingSection.timeline).toList(growable: false);

    return Scaffold(
      backgroundColor: PicstouchPalette.backdrop,
      appBar: AppBar(
        backgroundColor: PicstouchPalette.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => context.router.maybePop(),
          tooltip: '뒤로가기',
        ),
        title: const Text('settings').tr(),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: PicstouchPalette.border.withOpacity(0.5)),
        ),
      ),
      body: SafeArea(
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const _SettingsHeroCard(),
                    const SizedBox(height: 20),
                    const _StorageUsageCard(),
                    const SizedBox(height: 20),
                    const _ServerConnectionCard(),
                    const SizedBox(height: 20),
                    _SettingsSectionGrid(sections: sections),
                    const SizedBox(height: 24),
                    const _QuickActionsRow(),
                    const SizedBox(height: 24),
                    const _SignOutButton(),
                    const SizedBox(height: 16),
                    const _SettingsFooter(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

@RoutePage()
class SettingsSubPage extends StatelessWidget {
  const SettingsSubPage(this.section, {super.key});

  final SettingSection section;

  @override
  Widget build(BuildContext context) {
    context.locale;
    return SafeArea(
      bottom: true,
      top: false,
      right: true,
      child: Scaffold(
        appBar: AppBar(centerTitle: false, title: Text(section.title).tr()),
        body: section.widget,
      ),
    );
  }
}

class _SettingsHeroCard extends HookConsumerWidget {
  const _SettingsHeroCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authProvider);
    final user = ref.watch(currentUserProvider);
    final uploadState = ref.watch(uploadProfileImageProvider);
    final isReadonlyModeEnabled = ref.watch(readonlyModeProvider);
    final isUploading = uploadState.status == UploadProfileStatus.loading;
    final colorScheme = context.colorScheme;

    void toggleReadonlyMode() {
      if (!Store.isBetaTimelineEnabled) return;
      final enabled = ref.read(readonlyModeProvider);
      ref.read(readonlyModeProvider.notifier).toggleReadonlyMode();
      context.scaffoldMessenger.showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            (enabled ? "readonly_mode_disabled" : "readonly_mode_enabled").tr(),
            style: context.textTheme.bodyLarge?.copyWith(color: context.primaryColor),
          ),
        ),
      );
    }

    Widget avatar() {
      if (user == null) {
        return Container(
          width: 72,
          height: 72,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white24),
          child: const Padding(padding: EdgeInsets.all(14), child: ImmichLogo(size: 36)),
        );
      }
      if (isUploading) {
        return const SizedBox(height: 72, width: 72, child: ImmichLoadingIndicator(borderRadius: 36));
      }
      return UserCircleAvatar(radius: 36, size: 72, user: user);
    }

    final displayName = (user?.name.trim().isNotEmpty ?? false) ? user!.name : authState.name;
    final displayEmail = (user?.email.trim().isNotEmpty ?? false) ? user!.email : authState.userEmail;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: PicstouchPalette.heroCard(radius: 32, blur: 40),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              // GestureDetector(
              //   onTap: pickUserProfileImage,
              //   onLongPress: toggleReadonlyMode,
              //   child: Stack(
              //     clipBehavior: Clip.none,
              //     children: [
              //       AbsorbPointer(child: avatar()),
              //       if (!isReadonlyModeEnabled)
              //         Positioned(
              //           bottom: -4,
              //           right: -4,
              //           child: Container(
              //             padding: const EdgeInsets.all(6),
              //             decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
              //             child: Icon(Icons.camera_alt_rounded, size: 16, color: colorScheme.primary),
              //           ),
              //         ),
              //     ],
              //   ),
              // ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayName.isNotEmpty ? displayName : '계정 정보 불러오는 중...',
                      style: getTextStyle(24, FontWeight.w700, color: Colors.white),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      displayEmail.isNotEmpty ? displayEmail : ' ',
                      style: getTextStyle(15, FontWeight.w500, color: Colors.white, opacity: 0.85),
                    ),
                  ],
                ),
              ),
              Icon(Icons.verified_user, color: Colors.white.withOpacity(0.8)),
            ],
          ),
        ],
      ),
    );
  }
}

class _StorageUsageCard extends ConsumerWidget {
  const _StorageUsageCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final BackUpState backupState = ref.watch(backupProvider);
    final user = ref.watch(currentUserProvider);
    var percentage = backupState.serverInfo.diskUsagePercentage / 100;
    var usedDiskSpace = backupState.serverInfo.diskUse;
    var totalDiskSpace = backupState.serverInfo.diskSize;

    if (user != null && user.hasQuota) {
      usedDiskSpace = formatBytes(user.quotaUsageInBytes);
      totalDiskSpace = formatBytes(user.quotaSizeInBytes);
      percentage = user.quotaSizeInBytes == 0 ? 0 : user.quotaUsageInBytes / user.quotaSizeInBytes;
    }

    percentage = percentage.isFinite ? min(percentage, 1.0) : 0;

    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'backup_controller_page_server_storage'.tr(),
            style: getTextStyle(16, FontWeight.w700, color: PicstouchPalette.textPrimary),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: LinearProgressIndicator(
              value: percentage,
              minHeight: 14,
              backgroundColor: PicstouchPalette.surfaceMuted,
              valueColor: const AlwaysStoppedAnimation(PicstouchPalette.primary),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'backup_controller_page_storage_format'.tr(namedArgs: {'used': usedDiskSpace, 'total': totalDiskSpace}),
            style: getTextStyle(14, FontWeight.w500, color: PicstouchPalette.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _ServerConnectionCard extends ConsumerWidget {
  const _ServerConnectionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(connectionStatusProvider);
    final notifier = ref.read(connectionStatusProvider.notifier);
    final discoveryService = ref.read(serverDiscoveryServiceProvider);
    final websocketNotifier = ref.read(websocketProvider.notifier);
    const connectedColor = Color(0xFF22C55E);
    const disconnectedColor = Color(0xFFEF4444);
    final accentColor = status.websocketConnected ? connectedColor : disconnectedColor;
    final statusTitle = status.websocketConnected ? 'server_online'.tr() : 'server_offline'.tr();
    final heroDescription =
        status.websocketConnected ? 'server_connection_hero_ok'.tr() : 'server_connection_hero_issue'.tr();
    final lastCheckText = status.lastCheckedAt == null
        ? 'server_connection_last_check_never'.tr()
        : DateFormat('yyyy.MM.dd HH:mm:ss').format(status.lastCheckedAt!.toLocal());

    Future<void> runConnectionCheck() async {
      await notifier.checkConnection();

      final latest = ref.read(connectionStatusProvider);
      if (latest.websocketConnected && latest.lastCheckSucceeded == true) {
        return;
      }

      final didConnect = await discoveryService.triggerDiscovery(force: true);
      if (didConnect) {
        websocketNotifier.connect();
      }
      await notifier.checkConnection();

      final message = discoveryService.messageNotifier.value;
      if (message != null && context.mounted) {
        context.showSnackBar(SnackBar(content: Text(message)));
      }
    }

    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  status.websocketConnected ? Icons.check_rounded : Icons.warning_amber_rounded,
                  color: accentColor,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '서버 연결 상태',
                      style: getTextStyle(16, FontWeight.w700, color: PicstouchPalette.textPrimary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      heroDescription,
                      style: getTextStyle(13, FontWeight.w500, color: PicstouchPalette.textSecondary, opacity: 0.9),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: accentColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusTitle,
                  style: getTextStyle(12, FontWeight.w700, color: accentColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _InfoRow(label: 'server_connection_last_check'.tr(), value: lastCheckText),
          const SizedBox(height: 8),
          _InfoRow(label: 'server_connection_channel_status'.tr(), value: statusTitle, valueColor: accentColor),
          if (status.lastError != null) ...[
            const SizedBox(height: 8),
            _InfoRow(
              label: 'server_connection_last_error'.tr(),
              value: status.lastError!,
              valueColor: context.colorScheme.error,
            ),
          ],
          if (status.isChecking) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: accentColor),
                ),
                const SizedBox(width: 10),
                Text('loading'.tr()),
              ],
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.refresh_rounded),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(44),
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
            ),
            onPressed: status.isChecking ? null : runConnectionCheck,
            label: Text('server_connection_ping_button'.tr()),
          ),
        ],
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PicstouchPalette.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(color: PicstouchPalette.primary.withOpacity(0.12), blurRadius: 30, offset: const Offset(0, 16)),
        ],
      ),
      child: child,
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.isLink = false, this.valueColor});

  final String label;
  final String value;
  final bool isLink;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final textStyle = getTextStyle(14, FontWeight.w600, color: PicstouchPalette.textPrimary);
    final valueStyle = getTextStyle(
      14,
      FontWeight.w600,
      color: valueColor ?? (isLink ? PicstouchPalette.primary : PicstouchPalette.textPrimary),
    );

    return GestureDetector(
      onTap: isLink && value.startsWith('http')
          ? () => launchUrl(Uri.parse(value), mode: LaunchMode.externalApplication)
          : null,
      child: Row(
        children: [
          Expanded(child: Text(label, style: textStyle)),
          Expanded(
            child: Text(value, style: valueStyle, textAlign: TextAlign.end, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _SettingsSectionGrid extends StatelessWidget {
  const _SettingsSectionGrid({required this.sections});

  final List<SettingSection> sections;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: sections
          .map(
            (section) => _SectionCard(
              section: section,
              onTap: () {
                context.pushRoute(SettingsSubRoute(section: section));
              },
            ),
          )
          .toList(),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.section, required this.onTap});

  final SettingSection section;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cardWidth = max((MediaQuery.of(context).size.width - 72) / 2, 160.0);
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: PicstouchPalette.surface,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: PicstouchPalette.primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(section.icon, color: PicstouchPalette.primary),
                ),
                const SizedBox(width: 20),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      section.title.tr(),
                      style: getTextStyle(16, FontWeight.w700, color: PicstouchPalette.textPrimary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      section.subtitle.tr(),
                      style: getTextStyle(13, FontWeight.w500, color: PicstouchPalette.textSecondary, opacity: 0.9),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickActionsRow extends StatelessWidget {
  const _QuickActionsRow();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Logs / Sync status / Licenses quick actions are hidden per request.
        // Row(
        //   children: [
        //     Expanded(
        //       child: OutlinedButton.icon(
        //         onPressed: () => context.pushRoute(const AppLogRoute()),
        //         icon: const Icon(Icons.assignment_outlined),
        //         label: Text('profile_drawer_app_logs'.tr()),
        //         style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
        //       ),
        //     ),
        //     if (Store.isBetaTimelineEnabled) ...[
        //       const SizedBox(width: 12),
        //       Expanded(
        //         child: OutlinedButton.icon(
        //           onPressed: () => context.pushRoute(const SyncStatusRoute()),
        //           icon: const Icon(Icons.sync_rounded),
        //           label: Text('sync_status'.tr()),
        //           style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 16)),
        //         ),
        //       ),
        //     ],
        //   ],
        // ),
        // const SizedBox(height: 12),
        // Wrap(
        //   spacing: 16,
        //   runSpacing: 8,
        //   children: [
        //     TextButton(
        //       onPressed: () async {
        //         final packageInfo = await PackageInfo.fromPlatform();
        //         // ignore: use_build_context_synchronously
        //         showLicensePage(
        //           context: context,
        //           applicationIcon: const Padding(
        //             padding: EdgeInsets.symmetric(vertical: 10),
        //             child: ImmichLogo(size: 40),
        //           ),
        //           applicationVersion: packageInfo.version,
        //         );
        //       },
        //       child: Text('licenses'.tr()),
        //     ),
        //   ],
        // ),
      ],
    );
  }
}

class _SignOutButton extends HookConsumerWidget {
  const _SignOutButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoggingOut = useState(false);
    final isWithdrawing = useState(false);

    Future<void> handleSignOut() async {
      if (isLoggingOut.value) return;
      // Prevent stacking multiple dialogs by double-tap.
      isLoggingOut.value = true;
      final shouldSignOut = await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (BuildContext ctx) {
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            insetPadding: const EdgeInsets.symmetric(horizontal: 28),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: context.colorScheme.error.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.logout_rounded, color: context.colorScheme.error),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "app_bar_signout_dialog_content".tr(),
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: context.colorScheme.onSurface,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            foregroundColor: ColorPalette.primary,
                            side: BorderSide(color: ColorPalette.primary.withOpacity(0.4)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text("cancel".tr()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            backgroundColor: context.colorScheme.error,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text("yes".tr()),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
      if (shouldSignOut != true) {
        isLoggingOut.value = false;
        return;
      }

      try {
        await ref.read(authProvider.notifier).logout();
        ref.read(manualUploadProvider.notifier).cancelBackup();
        ref.read(backupProvider.notifier).cancelBackup();
        ref.read(assetProvider.notifier).clearAllAssets();
        ref.read(websocketProvider.notifier).disconnect();
        if (context.mounted) {
          context.router.root.replaceAll([const LoginRoute()]);
        }
      } finally {
        isLoggingOut.value = false;
      }
    }

    Future<void> handleWithdraw() async {
      if (isWithdrawing.value) return;
      isWithdrawing.value = true;

      final shouldProceed = await showDialog<bool>(
        context: context,
        barrierDismissible: true,
        builder: (BuildContext ctx) {
          return Dialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            insetPadding: const EdgeInsets.symmetric(horizontal: 28),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: context.colorScheme.error.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.person_off_rounded, color: context.colorScheme.error),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '회원탈퇴',
                          style: context.textTheme.titleMedium?.copyWith(
                            color: context.colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '회원탈퇴 시 계정 정보가 삭제되며 되돌릴 수 없습니다.\n휴대폰 인증 후 탈퇴가 진행됩니다.',
                    style: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            foregroundColor: ColorPalette.primary,
                            side: BorderSide(color: ColorPalette.primary.withOpacity(0.4)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text('cancel'.tr()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            backgroundColor: context.colorScheme.error,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: const Text('휴대폰 인증 후 탈퇴'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );

      if (shouldProceed != true) {
        isWithdrawing.value = false;
        return;
      }

      try {
        final result = await ref.read(authProvider.notifier).requestWithdrawCode();
        final verificationId = result['verificationId']?.toString();
        if (verificationId == null || verificationId.isEmpty) {
          throw Exception('인증 요청에 실패했습니다. 다시 시도해주세요.');
        }

        if (!context.mounted) return;

        final codeController = TextEditingController();
        final confirmed = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) {
            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              insetPadding: const EdgeInsets.symmetric(horizontal: 28),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '휴대폰 인증',
                      style: context.textTheme.titleMedium?.copyWith(
                        color: context.colorScheme.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '문자로 받은 인증번호를 입력하세요.',
                      style: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: codeController,
                      keyboardType: TextInputType.number,
                      textInputAction: TextInputAction.done,
                      decoration: const InputDecoration(
                        labelText: '인증번호',
                        hintText: '4~8자리',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            child: Text('cancel'.tr()),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            style: FilledButton.styleFrom(
                              backgroundColor: context.colorScheme.error,
                              foregroundColor: Colors.white,
                            ),
                            child: const Text('탈퇴'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );

        if (confirmed != true) {
          codeController.dispose();
          return;
        }

        final code = codeController.text.trim();
        codeController.dispose();
        if (code.isEmpty) {
          throw Exception('인증번호를 입력하세요.');
        }

        await ref.read(authProvider.notifier).verifyPhoneCode(verificationId: verificationId, code: code);
        await ref.read(authProvider.notifier).confirmWithdraw(verificationId: verificationId);

        if (!context.mounted) return;

        ImmichToast.show(context: context, msg: '회원탈퇴가 완료되었습니다.', toastType: ToastType.success);

        try {
          await ref.read(authProvider.notifier).logout();
        } catch (_) {
          // ignore logout errors; still navigate to login.
        }
        ref.read(manualUploadProvider.notifier).cancelBackup();
        ref.read(backupProvider.notifier).cancelBackup();
        ref.read(assetProvider.notifier).clearAllAssets();
        ref.read(websocketProvider.notifier).disconnect();
        if (context.mounted) {
          context.router.root.replaceAll([const LoginRoute()]);
        }
      } catch (error) {
        final message = error.toString();
        final invalidCentralToken =
            message.contains('유효하지 않은 토큰') ||
            message.contains('인증 토큰이 필요합니다') ||
            message.contains('만료된 세션');

        if (context.mounted) {
          ImmichToast.show(
            context: context,
            msg: invalidCentralToken ? '로그인이 만료되었습니다. 다시 로그인 후 탈퇴를 진행해주세요.' : message,
            toastType: ToastType.error,
          );
        }

        if (invalidCentralToken) {
          try {
            await ref.read(authProvider.notifier).logout();
          } catch (_) {}
          ref.read(manualUploadProvider.notifier).cancelBackup();
          ref.read(backupProvider.notifier).cancelBackup();
          ref.read(assetProvider.notifier).clearAllAssets();
          ref.read(websocketProvider.notifier).disconnect();
          if (context.mounted) {
            context.router.root.replaceAll([const LoginRoute()]);
          }
        }
      } finally {
        isWithdrawing.value = false;
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          onPressed: handleSignOut,
          icon: isLoggingOut.value
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.logout_rounded),
          style: ElevatedButton.styleFrom(
            backgroundColor: context.colorScheme.error,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          ),
          label: Text('sign_out'.tr()),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: handleWithdraw,
            style: TextButton.styleFrom(
              foregroundColor: context.colorScheme.outline,
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
            ),
            child: isWithdrawing.value
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('회원탈퇴'),
          ),
        ),
      ],
    );
  }
}

class _SettingsFooter extends StatelessWidget {
  const _SettingsFooter();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '© ${DateTime.now().year} Picstouch',
          style: getTextStyle(12, FontWeight.w500, color: PicstouchPalette.textSecondary, opacity: 0.9),
        ),
        const SizedBox(height: 4),
        FutureBuilder<PackageInfo>(
          future: PackageInfo.fromPlatform(),
          builder: (context, snapshot) {
            final version = snapshot.data?.version ?? '';
            final build = snapshot.data?.buildNumber ?? '';
            final text = version.isEmpty ? '앱 버전을 확인 중...' : '앱 버전 $version ($build)';
            return Text(
              text,
              style: getTextStyle(12, FontWeight.w500, color: PicstouchPalette.textSecondary, opacity: 0.8),
              textAlign: TextAlign.center,
            );
          },
        ),
      ],
    );
  }
}
