import 'dart:async';
import 'dart:io';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/domain/models/album/local_album.model.dart';
import 'package:picstouch_mobile/domain/services/sync_linked_album.service.dart';
import 'package:picstouch_mobile/extensions/build_context_extensions.dart';
import 'package:picstouch_mobile/extensions/translate_extensions.dart';
import 'package:picstouch_mobile/providers/app_settings.provider.dart';
import 'package:picstouch_mobile/providers/background_sync.provider.dart';
import 'package:picstouch_mobile/providers/backup/backup_album.provider.dart';
import 'package:picstouch_mobile/providers/backup/drift_backup.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/platform.provider.dart';
import 'package:picstouch_mobile/providers/infrastructure/sync.provider.dart';
import 'package:picstouch_mobile/providers/gallery_permission.provider.dart';
import 'package:picstouch_mobile/providers/user.provider.dart';
import 'package:picstouch_mobile/services/app_settings.service.dart';
import 'package:picstouch_mobile/utils/debug_print.dart';
import 'package:picstouch_mobile/widgets/backup/drift_album_info_list_tile.dart';
import 'package:logging/logging.dart';
import 'package:permission_handler/permission_handler.dart';
// ignore: import_rule_photo_manager
import 'package:photo_manager/photo_manager.dart';

const Color _selectionPrimary = Color(0xFF3563E9);
const Color _selectionSoft = Color(0xFFF4F6FB);
const Color _selectionMuted = Color(0xFF6B7280);

@RoutePage()
class DriftBackupAlbumSelectionPage extends ConsumerStatefulWidget {
  const DriftBackupAlbumSelectionPage({super.key});

  @override
  ConsumerState<DriftBackupAlbumSelectionPage> createState() => _DriftBackupAlbumSelectionPageState();
}

class _DriftBackupAlbumSelectionPageState extends ConsumerState<DriftBackupAlbumSelectionPage> {
  String _searchQuery = '';
  int _initialTotalAssetCount = 0;
  late TextEditingController _searchController;
  Future? _handleLinkedAlbumFuture;
  PermissionState? _pmPermission;
  bool _didAutoRequestPermission = false;
  bool _hasAttemptedLoad = false;
  bool _isLoadingAlbums = false;
  bool _timedOut = false;
  Timer? _timeoutTimer;
  late final _DriftBackupAlbumSelectionLifecycleObserver _lifecycleObserver;
  Future<void>? _albumSyncFuture;
  int? _pmAlbumCount;
  int? _nativeAlbumCount;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();

    _lifecycleObserver = _DriftBackupAlbumSelectionLifecycleObserver(onResumed: () async {
      // When returning from Settings, permission state changes but our cached PermissionState doesn't.
      // Refresh both permission systems and reload albums.
      await _ensurePermissionAndLoadAlbums(force: true);
    });
    WidgetsBinding.instance.addObserver(_lifecycleObserver);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_ensurePermissionAndLoadAlbums());
    });

    ref.read(backupAlbumProvider.notifier).getAll();

    _initialTotalAssetCount = ref.read(driftBackupProvider.select((p) => p.totalCount));

    _timeoutTimer?.cancel();
    _timeoutTimer = Timer(const Duration(seconds: 8), () {
      if (!mounted) return;
      setState(() {
        _timedOut = true;
      });
    });
  }

  bool get _hasGalleryPermission {
    final status = ref.read(galleryPermissionNotifier);
    return status.isGranted || status.isLimited;
  }

  bool get _canRequestGalleryPermission {
    final status = ref.read(galleryPermissionNotifier);
    return !status.isPermanentlyDenied && !status.isRestricted;
  }

  Future<void> _ensurePermissionAndLoadAlbums({bool force = false}) async {
    // Refresh current permission status first, so we don't rely on stale state after settings changes.
    await ref.read(galleryPermissionNotifier.notifier).getGalleryPermissionStatus();

    // Auto-request permission once when the user lands on this screen.
    // If the OS doesn't show the dialog (permanently denied), we fall back to settings.
    if (!_didAutoRequestPermission && !_hasGalleryPermission && _canRequestGalleryPermission) {
      _didAutoRequestPermission = true;
      final requested = await ref.read(galleryPermissionNotifier.notifier).requestGalleryPermission();
      dPrint(() => '[DriftBackupAlbumSelection] permission requested -> $requested');
    }

    _hasAttemptedLoad = true;
    _isLoadingAlbums = true;

    if (mounted) setState(() {});

    try {
      _pmPermission = await PhotoManager.requestPermissionExtend();
      dPrint(() => '[DriftBackupAlbumSelection] PhotoManager pm.hasAccess=${_pmPermission?.hasAccess}');

      if (!mounted) return;
      setState(() {});

      final perm = ref.read(galleryPermissionNotifier);
      final hasPermission = perm.isGranted || perm.isLimited;
      final pmHasAccess = _pmPermission?.hasAccess ?? false;
      if (hasPermission && pmHasAccess) {
        try {
          _pmAlbumCount = await PhotoManager.getAssetPathList(type: RequestType.common).then((a) => a.length);
          dPrint(() => '[DriftBackupAlbumSelection] PhotoManager getAssetPathList count=$_pmAlbumCount');
        } catch (e) {
          dPrint(() => '[DriftBackupAlbumSelection] PhotoManager getAssetPathList error=$e');
        }

        try {
          _nativeAlbumCount = await ref.read(nativeSyncApiProvider).getAlbums().then((a) => a.length);
          dPrint(() => '[DriftBackupAlbumSelection] native getAlbums count=$_nativeAlbumCount');
        } catch (e) {
          dPrint(() => '[DriftBackupAlbumSelection] native getAlbums error=$e');
        }

        // Ensure local albums are synced into the local DB. Without this, the album list can be 0 even with permission.
        if (_albumSyncFuture == null || force || ref.read(backupAlbumProvider).isEmpty) {
          dPrint(() => '[DriftBackupAlbumSelection] syncing device albums (full)');
          _albumSyncFuture = ref.read(localSyncServiceProvider).sync(full: true);
        }
        await _albumSyncFuture;

        dPrint(() => '[DriftBackupAlbumSelection] loading albums from DB...');
        await ref.read(backupAlbumProvider.notifier).getAll();
        final count = ref.read(backupAlbumProvider).length;
        dPrint(() => '[DriftBackupAlbumSelection] albums loaded (count=$count)');
        if (mounted && count > 0 && _timedOut) {
          setState(() {
            _timedOut = false;
          });
        }
      } else if (force) {
        dPrint(
          () =>
              '[DriftBackupAlbumSelection] resume refresh: permission still missing (perm=$perm pmHasAccess=$pmHasAccess)',
        );
      }
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoadingAlbums = false;
      });
    }
  }

  Future<void> _retryLoad() async {
    if (!mounted) return;
    setState(() {
      _timedOut = false;
    });
    await _ensurePermissionAndLoadAlbums();
  }

  Future<void> _handlePagePopped() async {
    final user = ref.read(currentUserProvider);
    if (user == null) {
      return;
    }

    final enableSyncUploadAlbum = ref.read(appSettingsServiceProvider).getSetting(AppSettingsEnum.syncAlbums);
    final selectedAlbums = ref
        .read(backupAlbumProvider)
        .where((a) => a.backupSelection == BackupSelection.selected)
        .toList();

    if (enableSyncUploadAlbum && selectedAlbums.isNotEmpty) {
      setState(() {
        _handleLinkedAlbumFuture = ref.read(syncLinkedAlbumServiceProvider).manageLinkedAlbums(selectedAlbums, user.id);
      });
      await _handleLinkedAlbumFuture;
    }
  }

  @override
  void dispose() {
    _timeoutTimer?.cancel();
    _searchController.dispose();
    WidgetsBinding.instance.removeObserver(_lifecycleObserver);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final albums = ref.watch(backupAlbumProvider);
    final albumCount = albums.length;
    final permissionStatus = ref.watch(galleryPermissionNotifier);
    final hasPermission = permissionStatus.isGranted || permissionStatus.isLimited;
    final pmHasAccess = _pmPermission?.hasAccess ?? false;
    // Filter albums based on search query
    final filteredAlbums = albums.where((album) {
      if (_searchQuery.isEmpty) return true;
      return album.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    final selectedBackupAlbums = albums.where((album) => album.backupSelection == BackupSelection.selected).toList();
    final excludedBackupAlbums = albums.where((album) => album.backupSelection == BackupSelection.excluded).toList();

    Widget buildPermissionRequired() {
      final canRequest = !permissionStatus.isPermanentlyDenied && !permissionStatus.isRestricted;

      final title = (!hasPermission || !pmHasAccess)
          ? '앨범을 불러오려면 사진 접근 권한이 필요합니다.'
          : '앨범을 불러오지 못했습니다.';

      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.photo_library_outlined, size: 44),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Text(
                canRequest ? '아래 버튼을 눌러 권한을 허용해 주세요.' : '설정에서 사진 권한을 허용해 주세요.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 16),
              if (canRequest)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      await ref.read(galleryPermissionNotifier.notifier).requestGalleryPermission();
                      await _retryLoad();
                    },
                    child: const Text('권한 허용하기'),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: openAppSettings,
                  child: const Text('설정 열기'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: _retryLoad,
                  child: const Text('다시 시도'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget buildEmptyState() {
      final hint = (Platform.isAndroid)
          ? 'Android에서 사진 권한이 “선택한 사진만”이면 앨범 목록이 비어 있을 수 있어요. 설정에서 “모든 사진 및 동영상 허용”으로 변경해 주세요.'
          : '기기 사진 앱에 사진/앨범이 있는지 확인해 주세요.';

      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.photo_library_outlined, size: 44),
              const SizedBox(height: 12),
              const Text(
                '앨범을 찾을 수 없습니다.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Text(
                hint,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: openAppSettings,
                  child: const Text('설정 열기'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _retryLoad,
                  child: const Text('다시 시도'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) {
          await _handlePagePopped();

          final user = ref.read(currentUserProvider);
          if (user == null) {
            return;
          }

          final isBackupEnabled = ref.read(appSettingsServiceProvider).getSetting(AppSettingsEnum.enableBackup);
          await ref.read(driftBackupProvider.notifier).getBackupStatus(user.id);
          final currentTotalAssetCount = ref.read(driftBackupProvider.select((p) => p.totalCount));
          final totalChanged = currentTotalAssetCount != _initialTotalAssetCount;
          final backupNotifier = ref.read(driftBackupProvider.notifier);
          final backgroundSync = ref.read(backgroundSyncProvider);
          final nativeSync = ref.read(nativeSyncApiProvider);
          if (totalChanged) {
            // Waits for hashing to be cancelled before starting a new one
            unawaited(nativeSync.cancelHashing().whenComplete(() => backgroundSync.hashAssets()));
            if (isBackupEnabled) {
              unawaited(
                backupNotifier.cancel().whenComplete(
                  () => backgroundSync.syncRemote().then((success) {
                    if (success) {
                      return backupNotifier.startBackup(user.id);
                    } else {
                      Logger('DriftBackupAlbumSelectionPage').warning('Background sync failed, not starting backup');
                      backupNotifier.updateError(BackupError.syncFailed);
                    }
                  }),
                ),
              );
            }
          }

          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          leading: IconButton(
            onPressed: () async => await context.maybePop(),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          ),
          title: const Text("backup_album_selection_page_select_albums").t(context: context),
          centerTitle: true,
        ),
        body: (!hasPermission || !pmHasAccess)
            ? buildPermissionRequired()
            : (_hasAttemptedLoad && albumCount == 0 && (_timedOut || !_isLoadingAlbums))
            ? buildEmptyState()
            : Stack(
          children: [
            CustomScrollView(
              physics: const ClampingScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "backup_album_selection_page_select_albums",
                          style: context.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800, fontSize: 20),
                        ).tr(),
                        const SizedBox(height: 6),
                        Text(
                          '업로드할 앨범만 고르면 백업이 더 깔끔해집니다.',
                          style: context.textTheme.bodyMedium?.copyWith(color: _selectionMuted, fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(color: _selectionSoft, borderRadius: BorderRadius.circular(16)),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.04),
                                      blurRadius: 10,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: const Icon(Icons.cloud_done_rounded, color: _selectionPrimary, size: 26),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "albums_on_device_count".t(
                                        context: context,
                                        args: {'count': albumCount.toString()},
                                      ),
                                      style: context.textTheme.titleMedium?.copyWith(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 6,
                                      children: [
                                        _StatBadge(
                                          label: '백업 대상',
                                          value: selectedBackupAlbums.length.toString(),
                                          color: _selectionPrimary,
                                        ),
                                        _StatBadge(
                                          label: '제외됨',
                                          value: excludedBackupAlbums.length.toString(),
                                          color: Colors.redAccent,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        _AlbumSearchField(
                          controller: _searchController,
                          onChanged: (value) => setState(() => _searchQuery = value.trim()),
                          onClear: () => setState(() {
                            _searchQuery = '';
                            _searchController.clear();
                          }),
                        ),
                        if (Platform.isAndroid) ...[
                          const SizedBox(height: 10),
                          _SelectAllButton(filteredAlbums: filteredAlbums, selectedBackupAlbums: selectedBackupAlbums),
                        ],
                        const SizedBox(height: 8),
                        if (selectedBackupAlbums.isNotEmpty || excludedBackupAlbums.isNotEmpty)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '선택 현황',
                                style: context.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _SelectedAlbumNameChips(selectedBackupAlbums: selectedBackupAlbums),
                              if (excludedBackupAlbums.isNotEmpty) const SizedBox(height: 6),
                              if (excludedBackupAlbums.isNotEmpty)
                                _ExcludedAlbumNameChips(excludedBackupAlbums: excludedBackupAlbums),
                            ],
                          )
                        else
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              "backup_album_selection_page_albums_tap",
                              style: context.textTheme.bodyMedium?.copyWith(color: _selectionMuted, fontSize: 13),
                            ).t(context: context),
                          ),
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE8ECF3)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.touch_app_rounded, color: _selectionPrimary),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '앨범을 탭하면 백업/해제를 토글하고, 더블 탭하면 제외로 설정됩니다.',
                                  style: context.textTheme.bodySmall?.copyWith(color: _selectionMuted, fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                SliverLayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.crossAxisExtent > 600) {
                      return _AlbumSelectionGrid(filteredAlbums: filteredAlbums, searchQuery: _searchQuery);
                    } else {
                      return _AlbumSelectionList(filteredAlbums: filteredAlbums, searchQuery: _searchQuery);
                    }
                  },
                ),
              ],
            ),
            if (_handleLinkedAlbumFuture != null)
              FutureBuilder(
                future: _handleLinkedAlbumFuture,
                builder: (context, snapshot) {
                  return SizedBox(
                    height: double.infinity,
                    width: double.infinity,
                    child: Container(
                      color: context.scaffoldBackgroundColor.withValues(alpha: 0.8),
                      child: Center(
                        child: Column(
                          spacing: 16,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.max,
                          children: [
                            const CircularProgressIndicator(strokeWidth: 4),
                            Text('creating_linked_albums'.tr(), style: context.textTheme.labelLarge),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _DriftBackupAlbumSelectionLifecycleObserver with WidgetsBindingObserver {
  _DriftBackupAlbumSelectionLifecycleObserver({required this.onResumed});
  final Future<void> Function() onResumed;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(onResumed());
    }
  }
}

class _StatBadge extends StatelessWidget {
  const _StatBadge({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: context.textTheme.labelMedium?.copyWith(color: _selectionMuted, fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            value,
            style: context.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800, color: color, fontSize: 15),
          ),
        ],
      ),
    );
  }
}

class _AlbumSelectionList extends StatelessWidget {
  final List<LocalAlbum> filteredAlbums;
  final String searchQuery;

  const _AlbumSelectionList({required this.filteredAlbums, required this.searchQuery});

  @override
  Widget build(BuildContext context) {
    if (filteredAlbums.isEmpty && searchQuery.isNotEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text('album_search_not_found'.t(context: context)),
          ),
        ),
      );
    }

    if (filteredAlbums.isEmpty) {
      return const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()));
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(((context, index) {
          return DriftAlbumInfoListTile(album: filteredAlbums[index]);
        }), childCount: filteredAlbums.length),
      ),
    );
  }
}

class _AlbumSelectionGrid extends StatelessWidget {
  final List<LocalAlbum> filteredAlbums;
  final String searchQuery;

  const _AlbumSelectionGrid({required this.filteredAlbums, required this.searchQuery});

  @override
  Widget build(BuildContext context) {
    if (filteredAlbums.isEmpty && searchQuery.isNotEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Text('album_search_not_found'.t(context: context)),
          ),
        ),
      );
    }

    if (filteredAlbums.isEmpty) {
      return const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()));
    }

    return SliverPadding(
      padding: const EdgeInsets.all(12.0),
      sliver: SliverGrid.builder(
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 300,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: filteredAlbums.length,
        itemBuilder: ((context, index) {
          return DriftAlbumInfoListTile(album: filteredAlbums[index]);
        }),
      ),
    );
  }
}

class _AlbumSearchField extends StatelessWidget {
  const _AlbumSearchField({required this.controller, this.onChanged, this.onClear});

  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1F4F6),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 2),
            child: Icon(Icons.search_rounded, color: Color(0xFFB6BAC6), size: 20),
          ),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: context.textTheme.bodyMedium?.copyWith(fontSize: 14, fontWeight: FontWeight.w500),
              decoration: const InputDecoration(
                filled: true,
                isCollapsed: true,
                fillColor: Colors.transparent,
                contentPadding: EdgeInsets.symmetric(horizontal: 0, vertical: 10),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide.none),
                hintText: '앨범 이름으로 검색',
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              icon: Icon(Icons.close_rounded, color: context.colorScheme.outline, size: 18),
              onPressed: onClear,
            ),
        ],
      ),
    );
  }
}

class _SelectedAlbumNameChips extends ConsumerWidget {
  final List<LocalAlbum> selectedBackupAlbums;

  const _SelectedAlbumNameChips({required this.selectedBackupAlbums});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (selectedBackupAlbums.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: selectedBackupAlbums.map((album) {
        return _AlbumTag(
          label: album.name,
          color: _selectionPrimary,
          icon: Icons.check_rounded,
          onRemove: () => ref.read(backupAlbumProvider.notifier).deselectAlbum(album),
        );
      }).toList(),
    );
  }
}

class _ExcludedAlbumNameChips extends ConsumerWidget {
  final List<LocalAlbum> excludedBackupAlbums;

  const _ExcludedAlbumNameChips({required this.excludedBackupAlbums});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (excludedBackupAlbums.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: excludedBackupAlbums.map((album) {
        return _AlbumTag(
          label: album.name,
          color: Colors.redAccent,
          icon: Icons.remove_rounded,
          onRemove: () => ref.read(backupAlbumProvider.notifier).deselectAlbum(album),
        );
      }).toList(),
    );
  }
}

class _AlbumTag extends StatelessWidget {
  const _AlbumTag({required this.label, required this.color, required this.icon, this.onRemove});

  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onRemove,
        borderRadius: BorderRadius.circular(24),
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.08),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Text(
                label,
                style: context.textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w700, fontSize: 12),
              ),
              if (onRemove != null) ...[
                const SizedBox(width: 6),
                Icon(Icons.close_rounded, size: 16, color: color.withOpacity(0.8)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectAllButton extends ConsumerWidget {
  final List<LocalAlbum> filteredAlbums;
  final List<LocalAlbum> selectedBackupAlbums;

  const _SelectAllButton({required this.filteredAlbums, required this.selectedBackupAlbums});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canSelectAll = filteredAlbums.where((album) => album.backupSelection != BackupSelection.selected).isNotEmpty;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: canSelectAll
                  ? () {
                      for (final album in filteredAlbums) {
                        if (album.backupSelection != BackupSelection.selected) {
                          ref.read(backupAlbumProvider.notifier).selectAlbum(album);
                        }
                      }
                    }
                  : null,
              icon: const Icon(Icons.select_all),
              label: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Text("select_all".t(context: context)),
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                backgroundColor: _selectionPrimary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          const SizedBox(width: 8.0),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: selectedBackupAlbums.isNotEmpty
                  ? () {
                      for (final album in filteredAlbums) {
                        if (album.backupSelection == BackupSelection.selected) {
                          ref.read(backupAlbumProvider.notifier).deselectAlbum(album);
                        }
                      }
                    }
                  : null,
              icon: const Icon(Icons.deselect),
              label: Text('deselect_all'.t(context: context)),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12.0),
                foregroundColor: _selectionPrimary,
                side: BorderSide(color: _selectionPrimary.withOpacity(0.5)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
