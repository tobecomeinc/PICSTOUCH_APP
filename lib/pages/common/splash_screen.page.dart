import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/utils/background_sync.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';
import 'package:picstouch_mobile/providers/auth.provider.dart';
import 'package:picstouch_mobile/providers/background_sync.provider.dart';
import 'package:picstouch_mobile/providers/backup/backup.provider.dart';
import 'package:picstouch_mobile/providers/backup/drift_backup.provider.dart';
import 'package:picstouch_mobile/providers/gallery_permission.provider.dart';
import 'package:picstouch_mobile/providers/server_info.provider.dart';
import 'package:picstouch_mobile/providers/websocket.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/services/app_version.service.dart';
import 'package:picstouch_mobile/services/server_discovery.service.dart';
import 'package:logging/logging.dart';
import 'package:url_launcher/url_launcher.dart';

@RoutePage()
class SplashScreenPage extends StatefulHookConsumerWidget {
  const SplashScreenPage({super.key});

  @override
  SplashScreenPageState createState() => SplashScreenPageState();
}

class SplashScreenPageState extends ConsumerState<SplashScreenPage> {
  final log = Logger("SplashScreenPage");

  @override
  void initState() {
    super.initState();
    // Important: app entry must not be blocked by local server connectivity.
    // When the local Immich server is offline, users should still be able to enter the app
    // and see an "offline" state inside the UI.
    unawaited(_initializeConnectivity());
    unawaited(_startApp());
  }

  Future<void> _initializeConnectivity() async {
    try {
      final endpoint = await ref.read(authProvider.notifier).setOpenApiServiceEndpoint();
      logConnectionInfo(endpoint);
    } catch (error, stackTrace) {
      log.warning('Failed to set OpenAPI service endpoint (continuing startup)', error, stackTrace);
    } finally {
      unawaited(ref.read(serverDiscoveryServiceProvider).triggerDiscovery());
    }
  }

  void logConnectionInfo(String? endpoint) {
    if (endpoint == null) {
      return;
    }

    log.info("Resuming session at $endpoint");
  }

  Future<void> _startApp() async {
    final blockedByUpdate = await _enforceLatestVersion();
    if (blockedByUpdate) {
      return;
    }
    await resumeSession();
  }

  Future<void> resumeSession() async {
    if (!await _ensureSetupReady()) {
      return;
    }

    final isInstanceVerified = Store.get(StoreKey.centralInstanceVerified, false);
    final serverUrl = Store.tryGet(StoreKey.serverUrl);
    final endpoint = Store.tryGet(StoreKey.serverEndpoint);

    if (!isInstanceVerified || serverUrl == null || endpoint == null) {
      if (!mounted) return;
      context.replaceRoute(const SwInstallQuestionRoute());
      return;
    }

    final accessToken = Store.tryGet(StoreKey.accessToken);

    if (accessToken != null) {
      final infoProvider = ref.read(serverInfoProvider.notifier);
      final wsProvider = ref.read(websocketProvider.notifier);
      final backgroundManager = ref.read(backgroundSyncProvider);
      final backupProvider = ref.read(driftBackupProvider.notifier);

      try {
        final isSuccess = await ref.read(authProvider.notifier).saveAuthInfo(accessToken: accessToken);
        if (!isSuccess) {
          log.severe('Failed to resume session (saveAuthInfo returned false) - Logging out');
          await ref.read(authProvider.notifier).logout();
          if (!mounted) return;
          context.replaceRoute(const LoginRoute());
          return;
        }

        // Navigate immediately after restoring the local session.
        // Connection/bootstrap tasks run in background and must never block app entry.
        if (context.router.current.name == SplashScreenRoute.name) {
          final needBetaMigration = Store.get(StoreKey.needBetaMigration, false);
          if (needBetaMigration) {
            await Store.put(StoreKey.needBetaMigration, false);
            context.router.replaceAll([ChangeExperienceRoute(switchingToBeta: true)]);
          } else {
            context.replaceRoute(Store.isBetaTimelineEnabled ? const TabShellRoute() : const TabControllerRoute());
          }
        }

        unawaited(_bootstrapAfterLogin(
          wsProvider: wsProvider,
          infoProvider: infoProvider,
          backgroundManager: backgroundManager,
          backupProvider: backupProvider,
        ));
      } catch (exception, stackTrace) {
        log.severe('Failed to resume session (will logout)', exception, stackTrace);
        await ref.read(authProvider.notifier).logout();
        if (!mounted) return;
        context.replaceRoute(const LoginRoute());
        return;
      }
    } else {
      log.severe('Missing crucial offline login info - Logging out completely');
      ref.read(authProvider.notifier).logout();
      if (!await _ensureSetupReady()) {
        return;
      }
      if (!mounted) return;
      context.replaceRoute(const LoginRoute());
      return;
    }

    if (Store.isBetaTimelineEnabled) {
      return;
    }

    final hasPermission = await ref.read(galleryPermissionNotifier.notifier).hasPermission;
    if (hasPermission) {
      // Resume backup (if enable) then navigate
      ref.watch(backupProvider.notifier).resumeBackup();
    }
  }

  Future<void> _bootstrapAfterLogin({
    required WebsocketNotifier wsProvider,
    required ServerInfoNotifier infoProvider,
    required BackgroundSyncManager backgroundManager,
    required DriftBackupNotifier backupProvider,
  }) async {
    try {
      wsProvider.connect();
      infoProvider.getServerInfo();

      if (!Store.isBetaTimelineEnabled) {
        return;
      }

      bool syncSuccess = false;
      await Future.wait([
        backgroundManager.syncLocal(full: true),
        backgroundManager.syncRemote().then((success) => syncSuccess = success),
      ]);

      if (syncSuccess) {
        await Future.wait([
          backgroundManager.hashAssets(),
          _resumeBackup(backupProvider),
        ]);
      } else {
        backupProvider.updateError(BackupError.syncFailed);
        await backgroundManager.hashAssets();
      }

      if (Store.get(StoreKey.syncAlbums, false)) {
        await backgroundManager.syncLinkedAlbum();
      }
    } catch (error, stackTrace) {
      // Local server may be offline. Keep app usable and show offline status in the UI.
      log.warning('Post-login bootstrap failed (likely offline)', error, stackTrace);
    }
  }

  Future<void> _resumeBackup(DriftBackupNotifier notifier) async {
    final isEnableBackup = Store.get(StoreKey.enableBackup, false);

    if (isEnableBackup) {
      final currentUser = Store.tryGet(StoreKey.currentUser);
      if (currentUser != null) {
        notifier.handleBackupResume(currentUser.id);
      }
    }
  }

  Future<bool> _ensureSetupReady() async {
    final completed = Store.get(StoreKey.onboardingCompleted, false);
    if (!completed) {
      if (!mounted) return false;
      context.replaceRoute(const SetupOnboardingRoute());
      return false;
    }
    return true;
  }

  Future<bool> _enforceLatestVersion() async {
    try {
      final result = await ref.read(appVersionServiceProvider).checkForUpdate();
      if (!result.shouldUpdate) {
        return false;
      }
      if (!mounted) return true;
      unawaited(_showForceUpdateDialog(result));
      return true;
    } catch (error, stackTrace) {
      log.warning('Failed to enforce latest app version', error, stackTrace);
      return false;
    }
  }

  Future<void> _showForceUpdateDialog(AppUpdateCheckResult result) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        onWillPop: () async => false,
        child: Dialog(
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFFDF4F7), Color(0xFFE8F2FF)],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 22,
                  offset: const Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.system_update_alt, color: ColorPalette.primary),
                    SizedBox(width: 8),
                    Text(
                      '새 버전이 준비되었어요.',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: ColorPalette.textPrimary),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  '필수 업데이트를 진행해 주세요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.5, color: ColorPalette.textSecondary),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => _openStore(result),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ColorPalette.primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: const Text(
                      '업데이트하기',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openStore(AppUpdateCheckResult result) async {
    final urls = <Uri>[
      if (result.storeUrl != null) result.storeUrl!,
      if (result.fallbackStoreUrl != null) result.fallbackStoreUrl!,
    ];

    for (final uri in urls) {
      try {
        final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (launched) {
          return;
        }
      } catch (error) {
        log.warning('Failed to open store url $uri', error);
      }
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('스토어를 열 수 없습니다.')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final logoWidth = (constraints.maxWidth * 0.55).clamp(180.0, 240.0).toDouble();
          return Center(child: Image.asset('assets/logo/main-logo.png', width: logoWidth));
        },
      ),
    );
  }
}
