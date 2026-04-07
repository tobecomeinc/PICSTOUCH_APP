import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:picstouch_mobile/providers/notification_permission.provider.dart';
import 'package:picstouch_mobile/services/local_notification.service.dart';
import 'package:picstouch_mobile/utils/debug_print.dart';

final fcmNotificationServiceProvider = Provider((ref) => FcmNotificationService(ref));

class FcmNotificationService {
  final Ref _ref;

  FcmNotificationService(this._ref);

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    if (Platform.isIOS) {
      await FirebaseMessaging.instance.requestPermission(alert: true, badge: true, sound: true);
      await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
    } else {
      await _ref.read(notificationPermissionProvider.notifier).requestNotificationPermission();
    }

    FirebaseMessaging.onMessage.listen((message) async {
      final title = message.notification?.title?.trim();
      final body = message.notification?.body?.trim();
      if (title == null || title.isEmpty) return;
      if (body == null || body.isEmpty) return;

      try {
        await _ref.read(localNotificationService).showFcmNotification(title: title, body: body);
      } catch (error) {
        dPrint(() => '[FCM] Failed to show foreground notification: $error');
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      dPrint(() => '[FCM] onMessageOpenedApp data=${message.data}');
    });

    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      dPrint(() => '[FCM] getInitialMessage data=${initialMessage.data}');
    }
  }
}

