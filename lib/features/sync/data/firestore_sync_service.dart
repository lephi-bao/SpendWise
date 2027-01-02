import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../../core/database/database_helper.dart';
import '../../categories/data/category_repository.dart';

class SyncResult {
  const SyncResult({
    required this.pushedCount,
    required this.pulledCount,
    required this.syncedAt,
  });

  final int pushedCount;
  final int pulledCount;
  final DateTime syncedAt;
}

class FirestoreSyncService {
  FirestoreSyncService({FirebaseFirestore? firestore, DatabaseHelper? dbHelper})
    : _firestore = firestore ?? FirebaseFirestore.instance,
      _dbHelper = dbHelper ?? DatabaseHelper.instance;

  final FirebaseFirestore _firestore;
  final DatabaseHelper _dbHelper;

  static const int _batchLimit = 450; // Giới hạn của Firestore là 500 ops/batch
  static const List<String> _tables = ['categories', 'transactions', 'budgets'];

  String _lastSyncKey(String userId) => 'spendwise_last_sync_$userId';

  CollectionReference _collection(String userId, String table) {
    return _firestore.collection('users').doc(userId).collection(table);
  }

  /// Đồng bộ 2 chiều: Push local (is_synced = 0) -> Pull remote (updated_at > lastSync)
  Future<SyncResult> syncAll(String userId) async {
    final db = await _dbHelper.database;
    final prefs = await SharedPreferences.getInstance();
    final lastSyncMillis = prefs.getInt(_lastSyncKey(userId)) ?? 0;

    // 1. PUSH: categories -> transactions -> budgets
    var pushedCount = 0;
    for (final table in _tables) {
      pushedCount += await _pushTable(db: db, userId: userId, table: table);
    }

    // 2. PULL: lấy các bản ghi mới hơn lần sync gần nhất
    final remoteCategories = await _pullTable(
      userId: userId,
      table: 'categories',
      since: lastSyncMillis,
    );
    final remoteTransactions = await _pullTable(
      userId: userId,
      table: 'transactions',
      since: lastSyncMillis,
    );
    final remoteBudgets = await _pullTable(
      userId: userId,
      table: 'budgets',
      since: lastSyncMillis,
    );

    final allPulled = [
      ...remoteCategories,
      ...remoteTransactions,
      ...remoteBudgets,
    ];

    // 3. Khôi phục an toàn trong MỘT SQLite transaction
    if (allPulled.isNotEmpty) {
      await _dbHelper.restoreBackup(
        db: db,
        userId: userId,
        categories: remoteCategories,
        transactions: remoteTransactions,
        budgets: remoteBudgets,
      );

      // 4. Quy tắc 5: Chỉ seed danh mục mẫu khi server và SQLite đều trống hoàn toàn.
      final isServerEmpty =
          lastSyncMillis == 0 &&
          remoteCategories.isEmpty &&
          remoteTransactions.isEmpty &&
          remoteBudgets.isEmpty;
      if (isServerEmpty && !await _dbHelper.hasAnyCategory(db, userId)) {
        await CategoryRepository(db).seedDefaultsIfEmpty(userId);
        pushedCount += await _pushTable(
          db: db,
          userId: userId,
          table: 'categories',
        );
      }

      // Cập nhật mốc lastSync theo updated_at lớn nhất từ server trả về
      // (tránh lệch đồng hồ giữa các thiết bị).
      var maxUpdatedAt = lastSyncMillis;
      for (final row in allPulled) {
        final ts = (row['updated_at'] as num?)?.toInt() ?? 0;
        if (ts > maxUpdatedAt) maxUpdatedAt = ts;
      }
      await prefs.setInt(_lastSyncKey(userId), maxUpdatedAt);
    }

    return SyncResult(
      pushedCount: pushedCount,
      pulledCount: allPulled.length,
      syncedAt: DateTime.now(),
    );
  }

  Future<int> _pushTable({
    required Database db,
    required String userId,
    required String table,
  }) async {
    final rows = await db.query(
      table,
      where: 'user_id = ? AND is_synced = 0',
      whereArgs: [userId],
    );
    if (rows.isEmpty) return 0;

    var pushed = 0;
    for (var i = 0; i < rows.length; i += _batchLimit) {
      final chunk = rows.skip(i).take(_batchLimit).toList();
      final batch = _firestore.batch();

      final pendingMarks = <({String id, int updatedAt})>[];

      for (final row in chunk) {
        final id = row['id'] as String;
        final updatedAt = (row['updated_at'] as num).toInt();

        // Không đẩy cột nội bộ is_synced lên Firestore
        final payload = Map<String, dynamic>.from(row)..remove('is_synced');

        batch.set(
          _collection(userId, table).doc(id),
          payload,
          SetOptions(merge: true),
        );
        pendingMarks.add((id: id, updatedAt: updatedAt));
      }

      await batch.commit();

      // Đánh dấu từng dòng với điều kiện khớp updated_at để tránh race condition
      for (final mark in pendingMarks) {
        await _dbHelper.markAsSynced(
          db: db,
          table: table,
          userId: userId,
          id: mark.id,
          syncedUpdatedAt: mark.updatedAt,
        );
      }
      pushed += chunk.length;
    }

    return pushed;
  }

  Future<List<Map<String, dynamic>>> _pullTable({
    required String userId,
    required String table,
    required int since,
  }) async {
    final snapshot = await _collection(userId, table)
        .where('updated_at', isGreaterThan: since)
        .get(const GetOptions(source: Source.server));

    return snapshot.docs.map((doc) {
      final data = Map<String, dynamic>.from(
        doc.data() as Map<String, dynamic>,
      );
      data['id'] ??= doc.id;
      return _normalizeTypes(table, data);
    }).toList();
  }

  /// Đảm bảo kiểu số từ Firestore khớp với schema SQLite.
  Map<String, dynamic> _normalizeTypes(
    String table,
    Map<String, dynamic> data,
  ) {
    int toInt(dynamic v, [int fallback = 0]) => v is num ? v.toInt() : fallback;
    double toDouble(dynamic v, [double fallback = 0.0]) =>
        v is num ? v.toDouble() : fallback;

    data['updated_at'] = toInt(data['updated_at']);
    data['is_deleted'] = toInt(data['is_deleted']);

    if (table == 'categories') {
      data['is_default'] = toInt(data['is_default']);
    } else if (table == 'transactions') {
      data['amount'] = toDouble(data['amount']);
      data['occurred_at'] = toInt(data['occurred_at']);
    } else if (table == 'budgets') {
      data['limit_amount'] = toDouble(data['limit_amount']);
    }

    return data;
  }

  /// Đọc thời điểm sync gần nhất để hiển thị trên UI (tuỳ chọn).
  Future<DateTime?> getLastSyncedAt(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    final millis = prefs.getInt(_lastSyncKey(userId));
    if (millis == null || millis <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }
}
