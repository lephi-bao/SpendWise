import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:spendwise/app.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'firebase_options.dart';
import 'core/notifications/notification_service.dart';
import 'core/notifications/fcm_service.dart';

// import app widget hiện có của bạn ở đây

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (kIsWeb) {
    databaseFactory = databaseFactoryFfiWeb;
  }
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (!kIsWeb) {
    await FcmService.instance.init();
    await NotificationService.instance.init();
    await NotificationService.instance.requestPermission();
    await NotificationService.instance.scheduleDailyReminder();
  }
  runApp(
    const ProviderScope(
      child: SpendWiseApp(), // giữ nguyên tên widget gốc hiện có của bạn
    ),
  );
}
