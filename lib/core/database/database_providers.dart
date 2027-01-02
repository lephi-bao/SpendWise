import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite/sqflite.dart';

import '../../features/auth/presentation/auth_providers.dart';
import 'database_helper.dart';

final databaseProvider = FutureProvider<Database>((ref) async {
  return DatabaseHelper.instance.database;
});

/// Tự động lấy uid của tài khoản Firebase đang đăng nhập để tách dữ liệu SQLite.
final currentUserIdProvider = Provider<String>((ref) {
  return ref.watch(currentUserProvider)?.uid ?? 'local_user';
});
