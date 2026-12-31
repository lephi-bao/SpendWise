import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Handler chạy nền phải là top-level function.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint(
    'FCM background: ${message.messageId} - ${message.notification?.title}',
  );
}

class FcmService {
  FcmService._();
  static final FcmService instance = FcmService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  Future<void> init() async {
    if (kIsWeb) return;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    // Xin quyền thông báo (bắt buộc trên Android 13+)
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    // Đăng ký lắng nghe onRegistered trước khi gọi register()
    _messaging.onRegistered
        .listen((String installationId) {
          debugPrint('FCM Installation ID: $installationId');
        })
        .onError((Object err) {
          debugPrint('FCM register error: $err');
        });
    await _messaging.register();

    // Nhận thông báo khi app đang mở (foreground)
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint(
        'FCM foreground: ${message.notification?.title} - ${message.notification?.body}',
      );
    });
  }
}
