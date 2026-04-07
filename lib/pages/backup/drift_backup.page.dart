import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/models/album/local_album.model.dart';
import 'package:picstouch_mobile/domain/models/store.model.dart';
import 'package:picstouch_mobile/entities/store.entity.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/extensions/theme_extensions.dart';
import 'package:picstouch_mobile/extensions/translate_extensions.dart';
import 'package:picstouch_mobile/generated/intl_keys.g.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';
import 'package:picstouch_mobile/presentation/widgets/backup/backup_toggle_button.widget.dart';
import 'package:picstouch_mobile/providers/background_sync.provider.dart';
import 'package:picstouch_mobile/providers/backup/backup_album.provider.dart';
import 'package:picstouch_mobile/providers/backup/drift_backup.provider.dart';
import 'package:picstouch_mobile/providers/sync_status.provider.dart';
import 'package:picstouch_mobile/providers/user.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/widgets/backup/backup_info_card.dart';
import 'package:logging/logging.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:picstouch_mobile/pages/onboarding/onboarding_palette.dart';

const Color _backupPrimaryBlue = Color(0xFF3563E9);
const Color _backupSoftBlue = Color(0xFFE9F0FF);
const Color _backupTextMuted = Color(0xFF6B7280);

@RoutePage()
class DriftBackupPage extends ConsumerStatefulWidget {
  const DriftBackupPage({super.key});

  @override
  ConsumerState<DriftBackupPage> createState() => _DriftBackupPageState();
}

class _DriftBackupPageState extends ConsumerState<DriftBackupPage> {
  bool? syncSuccess;

  @override
  void initState() {
    super.initState();

    WakelockPlus.enable();

    final currentUser = ref.read(currentUserProvider);
    if (currentUser == null) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ref.read(driftBackupProvider.notifier).getBackupStatus(currentUser.id);

      ref.read(driftBackupProvider.notifier).updateSyncing(true);
      syncSuccess = await ref.read(backgroundSyncProvider).syncRemote();
      ref
          .read(driftBackupProvider.notifier)
          .updateError(syncSuccess == true ? BackupError.none : BackupError.syncFailed);
      ref.read(driftBackupProvider.notifier).updateSyncing(false);

      if (mounted) {
        await ref.read(driftBackupProvider.notifier).getBackupStatus(currentUser.id);
      }
    });
  }

  @override
  dispose() {
    super.dispose();
    WakelockPlus.disable();
  }

  @override
  Widget build(BuildContext context) {
    final selectedAlbum = ref
        .watch(backupAlbumProvider)
        .where((album) => album.backupSelection == BackupSelection.selected)
        .toList();

    final error = ref.watch(driftBackupProvider.select((p) => p.error));

    final backupNotifier = ref.read(driftBackupProvider.notifier);
    final backupSyncManager = ref.read(backgroundSyncProvider);

    Future<void> startBackup() async {
      final currentUser = Store.tryGet(StoreKey.currentUser);
      if (currentUser == null) {
        return;
      }

      if (syncSuccess == null) {
        ref.read(driftBackupProvider.notifier).updateSyncing(true);
        syncSuccess = await backupSyncManager.syncRemote();
        ref.read(driftBackupProvider.notifier).updateSyncing(false);
      }

      await backupNotifier.getBackupStatus(currentUser.id);

      if (syncSuccess == false) {
        Logger("DriftBackupPage").warning("Remote sync did not complete successfully, skipping backup");
        backupNotifier.updateError(BackupError.syncFailed);
        return;
      }
      await backupNotifier.startBackup(currentUser.id);
    }

    Future<void> stopBackup() async {
      await backupNotifier.cancel();
    }

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => context.maybePop(true),
                          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "backup_controller_page_backup".t(),
                          style: context.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700, fontSize: 20),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => context.pushRoute(const DriftBackupOptionsRoute()),
                          icon: const Icon(Icons.settings_outlined),
                          tooltip: "backup_options".t(context: context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(color: _backupSoftBlue, borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                                child: Icon(Icons.cloud_upload_rounded, color: _backupPrimaryBlue),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('백업 상태', style: context.textTheme.bodySmall?.copyWith(color: _backupTextMuted)),
                                  Text(
                                    selectedAlbum.isEmpty ? '앨범을 먼저 선택해 주세요' : '모든 사진을 안전하게 보관 중',
                                    style: context.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: _StatPill(
                                  label: '전체',
                                  value: ref.watch(driftBackupProvider.select((p) => p.totalCount)).toString(),
                                  primary: _backupPrimaryBlue,
                                  soft: _backupSoftBlue,
                                  muted: _backupTextMuted,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _StatPill(
                                  label: '완료',
                                  value: ref.watch(driftBackupProvider.select((p) => p.backupCount)).toString(),
                                  accent: true,
                                  primary: _backupPrimaryBlue,
                                  soft: _backupSoftBlue,
                                  muted: _backupTextMuted,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _StatPill(
                                  label: '남음',
                                  value: ref.watch(driftBackupProvider.select((p) => p.remainderCount)).toString(),
                                  primary: _backupPrimaryBlue,
                                  soft: _backupSoftBlue,
                                  muted: _backupTextMuted,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
          if (selectedAlbum.isNotEmpty) ...[
            BackupToggleButton(
              onStart: () async => await startBackup(),
              onStop: () async {
                syncSuccess = null;
                await stopBackup();
              },
            ),
            ],
                    const SizedBox(height: 12),
                    const _BackupAlbumSelectionCard(),
                    const SizedBox(height: 12),
                    if (selectedAlbum.isNotEmpty) ...[
                      const _TotalCard(),
                      const _BackupCard(),
                      const _RemainderCard(),
                      const SizedBox(height: 6),

                      if (error == BackupError.syncFailed)
                        Container(
                          margin: const EdgeInsets.only(top: 12),
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                          decoration: BoxDecoration(
                            color: context.colorScheme.error.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.warning_amber_rounded, color: context.colorScheme.error),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  IntlKeys.backup_error_sync_failed.t(),
                                  style: context.textTheme.bodyMedium?.copyWith(color: context.colorScheme.error),
                                ),
                              ),
                            ],
                          ),
                        ),
                      TextButton.icon(
                        icon: const Icon(Icons.info_outline_rounded),
                        onPressed: () => context.pushRoute(const DriftUploadDetailRoute()),
                        label: Text("view_details".t(context: context)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SliverPadding(padding: EdgeInsets.only(bottom: 24)),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.label,
    required this.value,
    this.accent = false,
    required this.primary,
    required this.soft,
    required this.muted,
  });

  final String label;
  final String value;
  final bool accent;
  final Color primary;
  final Color soft;
  final Color muted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: accent ? primary : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent ? primary : soft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: context.textTheme.bodySmall?.copyWith(color: accent ? Colors.white70 : muted, fontSize: 11),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: context.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: accent ? Colors.white : context.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _BackupAlbumSelectionCard extends ConsumerWidget {
  const _BackupAlbumSelectionCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedAlbums = ref
        .watch(backupAlbumProvider)
        .where((album) => album.backupSelection == BackupSelection.selected)
        .toList();
    final excludedAlbums = ref
        .watch(backupAlbumProvider)
        .where((album) => album.backupSelection == BackupSelection.excluded)
        .toList();

    String albumSummary(List<LocalAlbum> albums) {
      if (albums.isEmpty) {
        return '선택된 앨범이 없습니다';
      }
      final names = albums
          .map(
            (album) =>
                (album.name == "Recent" || album.name == "Recents") ? "${album.name} (${'all'.tr()})" : album.name,
          )
          .toList();
      if (names.length <= 2) {
        return names.join(', ');
      }
      return "${names.take(2).join(', ')} 외 ${names.length - 2}개";
    }

    Widget pillRow({
      required IconData icon,
      required String label,
      required String value,
      required Color color,
      bool isEmpty = false,
    }) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isEmpty ? Colors.white : color.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(isEmpty ? 0.18 : 0.32)),
        ),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(color: color.withOpacity(0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: context.textTheme.labelLarge?.copyWith(color: _backupTextMuted)),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isEmpty ? context.colorScheme.onSurface : color,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _backupSoftBlue),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 12, offset: const Offset(0, 8))],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(
                      colors: [_backupPrimaryBlue, Color(0xFF5B7BFF)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: const Icon(Icons.photo_library_outlined, color: Colors.white),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "backup_controller_page_albums".t(context: context),
                        style: context.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, fontSize: 15),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "backup_controller_page_to_backup".t(context: context),
                        style: context.textTheme.bodySmall?.copyWith(color: _backupTextMuted, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: () async {
                    await context.pushRoute(const DriftBackupAlbumSelectionRoute());
                    final currentUser = ref.read(currentUserProvider);
                    if (currentUser == null) {
                      return;
                    }
                    ref.read(driftBackupProvider.notifier).getBackupStatus(currentUser.id);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: _backupPrimaryBlue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    "select".t(context: context),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            pillRow(
              icon: Icons.check_circle_rounded,
              label: "backup_controller_page_backup_selected".tr(),
              value: albumSummary(selectedAlbums),
              color: _backupPrimaryBlue,
              isEmpty: selectedAlbums.isEmpty,
            ),
            if (excludedAlbums.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      albumSummary(excludedAlbums),
                      style: context.textTheme.bodySmall?.copyWith(color: Colors.redAccent, fontSize: 12),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TotalCard extends ConsumerWidget {
  const _TotalCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totalCount = ref.watch(driftBackupProvider.select((p) => p.totalCount));

    return _StatInfoBox(
      label: "total".tr(),
      subtitle: "backup_controller_page_total_sub".tr(),
      value: totalCount.toString(),
      color: _backupPrimaryBlue,
    );
  }
}

class _BackupCard extends ConsumerWidget {
  const _BackupCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final backupCount = ref.watch(driftBackupProvider.select((p) => p.backupCount));
    final syncStatus = ref.watch(syncStatusProvider);

    return _StatInfoBox(
      label: "backup_controller_page_backup".tr(),
      subtitle: "backup_controller_page_backup_sub".tr(),
      value: backupCount.toString(),
      color: _backupPrimaryBlue,
      isLoading: syncStatus.isRemoteSyncing,
    );
  }
}

class _RemainderCard extends ConsumerWidget {
  const _RemainderCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final remainderCount = ref.watch(driftBackupProvider.select((p) => p.remainderCount));
    final syncStatus = ref.watch(syncStatusProvider);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _backupSoftBlue),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 6))],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.pending_outlined, color: context.colorScheme.onSurfaceVariant, size: 18),
                const SizedBox(width: 6),
                Text(
                  "backup_controller_page_remainder".t(context: context),
                  style: context.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const Spacer(),
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      remainderCount.toString(),
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: context.colorScheme.onSurface.withAlpha(syncStatus.isRemoteSyncing ? 120 : 230),
                        fontSize: 16,
                      ),
                    ),
                    if (syncStatus.isRemoteSyncing)
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.8,
                          color: context.colorScheme.onSurface.withAlpha(150),
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              "backup_controller_page_remainder_sub".t(context: context),
              style: context.textTheme.bodySmall?.copyWith(color: _backupTextMuted, fontSize: 12),
            ),
            const SizedBox(height: 10),
            const _PreparingStatus(),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () => context.pushRoute(const DriftBackupAssetDetailRoute()),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                foregroundColor: _backupPrimaryBlue,
              ),
              icon: const Icon(Icons.arrow_forward_ios, size: 14),
              label: Text(
                "view_details".t(context: context),
                style: context.textTheme.labelLarge?.copyWith(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatInfoBox extends StatelessWidget {
  const _StatInfoBox({
    required this.label,
    required this.subtitle,
    required this.value,
    required this.color,
    this.isLoading = false,
  });

  final String label;
  final String subtitle;
  final String value;
  final Color color;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _backupSoftBlue),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 6))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(shape: BoxShape.circle, color: color.withOpacity(0.12)),
            child: Icon(Icons.insert_photo_outlined, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: context.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, fontSize: 14)),
                const SizedBox(height: 4),
                Text(subtitle, style: context.textTheme.bodySmall?.copyWith(color: _backupTextMuted, fontSize: 12)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (isLoading)
                SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 1.8, color: color)),
              Text(
                value,
                style: context.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: color, fontSize: 16),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreparingStatus extends ConsumerStatefulWidget {
  const _PreparingStatus();

  @override
  _PreparingStatusState createState() => _PreparingStatusState();
}

class _PreparingStatusState extends ConsumerState {
  Timer? _pollingTimer;

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  void _startPollingIfNeeded() {
    if (_pollingTimer != null) return;

    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      final currentUser = ref.read(currentUserProvider);
      if (currentUser != null && mounted) {
        await ref.read(driftBackupProvider.notifier).getBackupStatus(currentUser.id);

        // Stop polling if processing count reaches 0
        final updatedProcessingCount = ref.read(driftBackupProvider.select((p) => p.processingCount));
        if (updatedProcessingCount == 0) {
          timer.cancel();
          _pollingTimer = null;
        }
      } else {
        timer.cancel();
        _pollingTimer = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final syncStatus = ref.watch(syncStatusProvider);
    final remainderCount = ref.watch(driftBackupProvider.select((p) => p.remainderCount));
    final processingCount = ref.watch(driftBackupProvider.select((p) => p.processingCount));
    final readyForUploadCount = remainderCount - processingCount;

    ref.listen<int>(driftBackupProvider.select((p) => p.processingCount), (previous, next) {
      if (next > 0 && _pollingTimer == null) {
        _startPollingIfNeeded();
      } else if (next == 0 && _pollingTimer != null) {
        _pollingTimer?.cancel();
        _pollingTimer = null;
      }
    });

    if (!syncStatus.isHashing) {
      return const SizedBox.shrink();
    }

    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(left: 1.0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8),
              decoration: BoxDecoration(
                color: context.colorScheme.surfaceContainerHigh.withValues(alpha: 0.5),
                shape: BoxShape.rectangle,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        "preparing".t(context: context),
                        style: context.textTheme.labelLarge?.copyWith(
                          color: context.colorScheme.onSurface.withAlpha(200),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 1.3)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    processingCount.toString(),
                    style: context.textTheme.titleMedium?.copyWith(
                      color: ColorPalette.primary,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 8),
            decoration: BoxDecoration(
              color: ColorPalette.primary.withValues(alpha: 0.08),
              borderRadius: const BorderRadius.only(topRight: Radius.circular(12), bottomRight: Radius.circular(12)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  "ready_for_upload".t(context: context),
                  style: context.textTheme.labelLarge?.copyWith(
                    color: context.colorScheme.onSurface.withAlpha(200),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  readyForUploadCount.toString(),
                  style: context.textTheme.titleMedium?.copyWith(
                    color: context.primaryColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
