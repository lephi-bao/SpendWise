import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../utils/app_date_utils.dart';

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const int _dailyReminderId = 900001;

  static const AndroidNotificationChannel _budgetChannel =
      AndroidNotificationChannel(
        'budget_alerts',
        'Cảnh báo ngân sách',
        description: 'Thông báo khi chi tiêu vượt 80% hoặc 100% ngân sách',
        importance: Importance.high,
      );

  static const AndroidNotificationChannel _reminderChannel =
      AndroidNotificationChannel(
        'daily_reminder',
        'Nhắc nhở ghi chép',
        description: 'Nhắc ghi chép thu chi hằng ngày',
        importance: Importance.defaultImportance,
      );

  Future<void> init() async {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Ho_Chi_Minh'));

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const settings = InitializationSettings(android: androidInit);
    await _plugin.initialize(settings: settings);

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.createNotificationChannel(_budgetChannel);
    await androidPlugin?.createNotificationChannel(_reminderChannel);
  }

  Future<void> requestPermission() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidPlugin?.requestNotificationsPermission();
  }

  /// Đặt lịch nhắc ghi chép hằng ngày (mặc định 20:00).
  Future<void> scheduleDailyReminder({int hour = 20, int minute = 0}) async {
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id: _dailyReminderId,
      title: 'SpendWise nhắc bạn',
      body: 'Đừng quên ghi chép các khoản thu chi hôm nay nhé!',
      scheduledDate: scheduled,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _reminderChannel.id,
          _reminderChannel.name,
          channelDescription: _reminderChannel.description,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Kiểm tra và bắn cảnh báo vượt 80% / 100% ngân sách (chỉ 1 lần/tháng/ngưỡng).
  Future<void> checkAndNotifyBudgetThreshold({
    required String userId,
    required String budgetId,
    required String budgetName,
    required String month, // vd: '2026-12'
    required double spent,
    required double limit,
  }) async {
    if (limit <= 0) return;
    final ratio = spent / limit;
    final threshold = ratio >= 1.0 ? 100 : (ratio >= 0.8 ? 80 : null);
    if (threshold == null) return;

    final prefs = await SharedPreferences.getInstance();
    final key = 'alert_${userId}_${budgetId}_${month}_$threshold';
    if (prefs.getBool(key) == true) return;

    final title = threshold == 100
        ? 'Đã vượt 100% ngân sách!'
        : 'Cảnh báo: Đã dùng hơn 80% ngân sách';
    final displayMonth = AppDateUtils.formatMonthKey(month);
    final body =
        '$budgetName tháng $displayMonth đã chi ${(ratio * 100).toStringAsFixed(0)}% hạn mức.';

    await _plugin.show(
      id: key.hashCode & 0x7fffffff,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _budgetChannel.id,
          _budgetChannel.name,
          channelDescription: _budgetChannel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );

    await prefs.setBool(key, true);
  }

  /// Quy tắc 7: Hủy toàn bộ thông báo cục bộ khi đăng xuất / đổi tài khoản.
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }
}
