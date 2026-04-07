import 'dart:io';

import 'package:background_downloader/background_downloader.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/constants/constants.dart';
import 'package:picstouch_mobile/extensions/string_extensions.dart';
import 'package:picstouch_mobile/models/upload/share_intent_attachment.model.dart';
import 'package:picstouch_mobile/providers/app_settings.provider.dart';
import 'package:picstouch_mobile/routing/router.dart';
import 'package:picstouch_mobile/services/app_settings.service.dart';
import 'package:picstouch_mobile/services/share_intent_service.dart';
import 'package:picstouch_mobile/services/upload.service.dart';
import 'package:path/path.dart';

final shareIntentUploadProvider = StateNotifierProvider<ShareIntentUploadStateNotifier, List<ShareIntentAttachment>>(
  (ref) => ShareIntentUploadStateNotifier(
    ref.watch(appRouterProvider),
    ref.watch(uploadServiceProvider),
    ref.watch(shareIntentServiceProvider),
    ref.watch(appSettingsServiceProvider),
  ),
);

class ShareIntentUploadStateNotifier extends StateNotifier<List<ShareIntentAttachment>> {
  final AppRouter router;
  final UploadService _uploadService;
  final ShareIntentService _shareIntentService;
  final AppSettingsService _appSettingsService;

  ShareIntentUploadStateNotifier(this.router, this._uploadService, this._shareIntentService, this._appSettingsService)
    : super([]) {
    _uploadService.taskStatusStream.listen(_updateUploadStatus);
    _uploadService.taskProgressStream.listen(_taskProgressCallback);
  }

  void init() {
    _shareIntentService.onSharedMedia = onSharedMedia;
    _shareIntentService.init();
  }

  void onSharedMedia(List<ShareIntentAttachment> attachments) {
    router.removeWhere((route) => route.name == "ShareIntentRoute");
    clearAttachments();
    addAttachments(attachments);
    router.push(ShareIntentRoute(attachments: attachments));
  }

  void addAttachments(List<ShareIntentAttachment> attachments) {
    if (attachments.isEmpty) {
      return;
    }
    state = [...state, ...attachments];
  }

  void removeAttachment(ShareIntentAttachment attachment) {
    final updatedState = state.where((element) => element != attachment).toList();
    if (updatedState.length != state.length) {
      state = updatedState;
    }
  }

  void clearAttachments() {
    if (state.isEmpty) {
      return;
    }

    state = [];
  }

  void _updateUploadStatus(TaskStatusUpdate task) async {
    if (task.status == TaskStatus.canceled) {
      return;
    }

    final taskId = task.task.taskId;
    final uploadStatus = switch (task.status) {
      TaskStatus.complete => UploadStatus.complete,
      TaskStatus.failed => UploadStatus.failed,
      TaskStatus.canceled => UploadStatus.canceled,
      TaskStatus.enqueued => UploadStatus.enqueued,
      TaskStatus.running => UploadStatus.running,
      TaskStatus.paused => UploadStatus.paused,
      TaskStatus.notFound => UploadStatus.notFound,
      TaskStatus.waitingToRetry => UploadStatus.waitingToRetry,
    };

    state = [
      for (final attachment in state)
        if (attachment.id == taskId.toInt()) attachment.copyWith(status: uploadStatus) else attachment,
    ];
  }

  void _taskProgressCallback(TaskProgressUpdate update) {
    // Ignore if the task is canceled or completed
    if (update.progress == downloadFailed || update.progress == downloadCompleted) {
      return;
    }

    final taskId = update.task.taskId;
    state = [
      for (final attachment in state)
        if (attachment.id == taskId.toInt()) attachment.copyWith(uploadProgress: update.progress) else attachment,
    ];
  }

  Future<void> upload(File file, {ShareIntentAttachmentType type = ShareIntentAttachmentType.image}) async {
    final stats = await file.stat();
    final task = await _uploadService.buildUploadTask(
      file,
      group: kManualUploadGroup,
      createdAt: stats.changed,
      modifiedAt: stats.modified,
      originalFileName: basename(file.path),
      deviceAssetId: hash(file.path).toString(),
      requiresWiFi: _requiresWifiFor(type),
      priority: 1,
    );

    await _uploadService.enqueueTasks([task]);
  }

  bool _requiresWifiFor(ShareIntentAttachmentType type) {
    final allowCellular = switch (type) {
      ShareIntentAttachmentType.video => _appSettingsService.getSetting(AppSettingsEnum.useCellularForUploadVideos),
      ShareIntentAttachmentType.image => _appSettingsService.getSetting(AppSettingsEnum.useCellularForUploadPhotos),
    };
    return !allowCellular;
  }
}
