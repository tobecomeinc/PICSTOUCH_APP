import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/providers/backup/manual_upload.provider.dart';
import 'package:picstouch_mobile/providers/notification_permission.provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:picstouch_mobile/utils/debug_print.dart';

final localNotificationService = Provider(
  (ref) => LocalNotificationService(ref.watch(notificationPermissionProvider), ref),
);

class LocalNotificationService {
  final FlutterLocalNotificationsPlugin _localNotificationPlugin = FlutterLocalNotificationsPlugin();
  final PermissionStatus _permissionStatus;
  final Ref ref;

  LocalNotificationService(this._permissionStatus, this.ref);

  static const fcmNotificationChannelId = 'picstouch/fcm';
  static const fcmNotificationChannelName = 'Picstouch 알림';
  static const fcmNotificationChannelDescription = '픽스터치 공지/프로모션 알림';

  static const fcmNotificationIdBase = 1000;

  static const manualUploadNotificationID = 4;
  static const manualUploadDetailedNotificationID = 5;
  static const manualUploadChannelName = 'Manual Asset Upload';
  static const manualUploadChannelID = 'immich/manualUpload';
  static const manualUploadChannelNameDetailed = 'Manual Asset Upload Detailed';
  static const manualUploadDetailedChannelID = 'immich/manualUploadDetailed';
  static const cancelUploadActionID = 'cancel_upload';

  Future<void> setup() async {
    const androidSetting = AndroidInitializationSettings('@drawable/notification_icon');
    const iosSetting = DarwinInitializationSettings();

    const initSettings = InitializationSettings(android: androidSetting, iOS: iosSetting);

    await _localNotificationPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onDidReceiveForegroundNotificationResponse,
    );

    final androidPlugin = _localNotificationPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(
      const AndroidNotificationChannel(
        fcmNotificationChannelId,
        fcmNotificationChannelName,
        description: fcmNotificationChannelDescription,
        importance: Importance.high,
      ),
    );
  }

  Future<void> showFcmNotification({
    required String title,
    required String body,
    int? id,
  }) async {
    final androidNotificationDetails = AndroidNotificationDetails(
      fcmNotificationChannelId,
      fcmNotificationChannelName,
      channelDescription: fcmNotificationChannelDescription,
      importance: Importance.high,
      priority: Priority.high,
    );

    const iosNotificationDetails = DarwinNotificationDetails(
      presentBadge: true,
      presentList: true,
      presentBanner: true,
      presentSound: true,
    );

    final notificationDetails = NotificationDetails(android: androidNotificationDetails, iOS: iosNotificationDetails);

    if (_permissionStatus == PermissionStatus.granted) {
      await _localNotificationPlugin.show(
        id ?? (DateTime.now().millisecondsSinceEpoch ~/ 1000) % 100000 + fcmNotificationIdBase,
        title,
        body,
        notificationDetails,
      );
    }
  }

  Future<void> _showOrUpdateNotification(
    int id,
    String title,
    String body,
    AndroidNotificationDetails androidNotificationDetails,
    DarwinNotificationDetails iosNotificationDetails,
  ) async {
    final notificationDetails = NotificationDetails(android: androidNotificationDetails, iOS: iosNotificationDetails);

    if (_permissionStatus == PermissionStatus.granted) {
      await _localNotificationPlugin.show(id, title, body, notificationDetails);
    }
  }

  Future<void> closeNotification(int id) {
    return _localNotificationPlugin.cancel(id);
  }

  Future<void> showOrUpdateManualUploadStatus(
    String title,
    String body, {
    bool? isDetailed,
    bool? presentBanner,
    bool? showActions,
    int? maxProgress,
    int? progress,
  }) {
    var notificationlId = manualUploadNotificationID;
    var androidChannelID = manualUploadChannelID;
    var androidChannelName = manualUploadChannelName;
    // Separate Notification for Info/Alerts and Progress
    if (isDetailed != null && isDetailed) {
      notificationlId = manualUploadDetailedNotificationID;
      androidChannelID = manualUploadDetailedChannelID;
      androidChannelName = manualUploadChannelNameDetailed;
    }
    // Progress notification
    final androidNotificationDetails = (maxProgress != null && progress != null)
        ? AndroidNotificationDetails(
            androidChannelID,
            androidChannelName,
            ticker: title,
            showProgress: true,
            onlyAlertOnce: true,
            maxProgress: maxProgress,
            progress: progress,
            indeterminate: false,
            playSound: false,
            priority: Priority.low,
            importance: Importance.low,
            ongoing: true,
            actions: (showActions ?? false)
                ? <AndroidNotificationAction>[
                    const AndroidNotificationAction(cancelUploadActionID, 'Cancel', showsUserInterface: true),
                  ]
                : null,
          )
        // Non-progress notification
        : AndroidNotificationDetails(androidChannelID, androidChannelName, playSound: false);

    final iosNotificationDetails = DarwinNotificationDetails(
      presentBadge: true,
      presentList: true,
      presentBanner: presentBanner,
    );

    return _showOrUpdateNotification(notificationlId, title, body, androidNotificationDetails, iosNotificationDetails);
  }

  void _onDidReceiveForegroundNotificationResponse(NotificationResponse notificationResponse) {
    // Handle notification actions
    switch (notificationResponse.actionId) {
      case cancelUploadActionID:
        {
          dPrint(() => "User cancelled manual upload operation");
          ref.read(manualUploadProvider.notifier).cancelBackup();
        }
    }
  }
}
