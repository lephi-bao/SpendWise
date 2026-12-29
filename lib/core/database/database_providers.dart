import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import 'database_helper.dart';

final databaseProvider = FutureProvider<Database>((ref) async {
  return DatabaseHelper.instance.database;
});

/// Tạm thời dùng user local cho giai đoạn chưa tích hợp Firebase Auth.
/// Khi đăng nhập thật ở Tuần 9-10, cập nhật state bằng uid từ FirebaseAuth.
class CurrentUserIdNotifier extends Notifier<String> {
  @override
  String build() => 'local_user';

  void setUserId(String userId) {
    state = userId;
  }
}

final currentUserIdProvider = NotifierProvider<CurrentUserIdNotifier, String>(
  CurrentUserIdNotifier.new,
);

// Cung cấp Database và user_id tạm thời
