import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart';

class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  static const String _dbName = 'spendwise.db';
  static const int _dbVersion = 1;

  Database? _database;

  Future<Database> get database async {
    if (_database != null && _database!.isOpen) return _database!;
    if (kIsWeb) {
      _database = await openAppDatabase(_dbName);
      return _database!;
    }
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, _dbName);
    _database = await openAppDatabase(path);
    return _database!;
  }

  /// Dùng chung cho cả app thật và unit test (sqflite_common_ffi).
  /// Trong unit test:
  ///   sqfliteFfiInit();
  ///   databaseFactory = databaseFactoryFfi;
  ///   final db = await DatabaseHelper.instance.openAppDatabase(inMemoryDatabasePath);
  Future<Database> openAppDatabase(String path) async {
    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        // Bắt buộc bật ở onConfigure để có hiệu lực trên mọi kết nối SQLite.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Bảng categories: Khóa chính kép (user_id, id) để dùng ID cố định cho danh mục mẫu.
    await db.execute('''
      CREATE TABLE categories (
        user_id TEXT NOT NULL,
        id TEXT NOT NULL,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
        icon TEXT NOT NULL,
        color_hex TEXT NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0,
        updated_at INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_synced INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (user_id, id)
      )
    ''');

    // 2. Bảng transactions: Tham chiếu khóa ngoại kép tới categories.
    await db.execute('''
      CREATE TABLE transactions (
        user_id TEXT NOT NULL,
        id TEXT NOT NULL,
        category_id TEXT NOT NULL,
        type TEXT NOT NULL CHECK (type IN ('income', 'expense')),
        amount REAL NOT NULL CHECK (amount > 0),
        note TEXT,
        occurred_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_synced INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (user_id, id),
        FOREIGN KEY (user_id, category_id) REFERENCES categories(user_id, id)
      )
    ''');

    // 3. Bảng budgets: category_id = NULL biểu thị ngân sách tổng của tháng.
    await db.execute('''
      CREATE TABLE budgets (
        user_id TEXT NOT NULL,
        id TEXT NOT NULL,
        category_id TEXT,
        month TEXT NOT NULL,
        limit_amount REAL NOT NULL CHECK (limit_amount > 0),
        updated_at INTEGER NOT NULL,
        is_deleted INTEGER NOT NULL DEFAULT 0,
        is_synced INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (user_id, id),
        FOREIGN KEY (user_id, category_id) REFERENCES categories(user_id, id)
      )
    ''');

    // Partial Unique Index: chặn trùng ngân sách TỔNG của tháng.
    await db.execute('''
      CREATE UNIQUE INDEX idx_unique_total_budget_per_month
      ON budgets (user_id, month)
      WHERE category_id IS NULL AND is_deleted = 0
    ''');

    // Partial Unique Index: chặn trùng ngân sách theo DANH MỤC trong cùng tháng.
    await db.execute('''
      CREATE UNIQUE INDEX idx_unique_category_budget_per_month
      ON budgets (user_id, month, category_id)
      WHERE category_id IS NOT NULL AND is_deleted = 0
    ''');

    await db.execute(
      'CREATE INDEX idx_tx_user_occurred ON transactions (user_id, is_deleted, occurred_at DESC)',
    );
    await db.execute(
      'CREATE INDEX idx_categories_sync ON categories (user_id, is_synced)',
    );
    await db.execute(
      'CREATE INDEX idx_tx_sync ON transactions (user_id, is_synced)',
    );
    await db.execute(
      'CREATE INDEX idx_budgets_sync ON budgets (user_id, is_synced)',
    );
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {}

  /// Khôi phục an toàn từ Firestore trong MỘT transaction.
  /// Ghi categories -> transactions -> budgets.
  /// Giữ nguyên is_deleted và KHÔNG ghi đè bản ghi cục bộ đang có is_synced = 0.
  Future<void> restoreBackup({
    required Database db,
    required String userId,
    required List<Map<String, dynamic>> categories,
    required List<Map<String, dynamic>> transactions,
    required List<Map<String, dynamic>> budgets,
  }) async {
    await db.transaction((txn) async {
      await _upsertRemoteRows(txn, 'categories', userId, categories);
      await _upsertRemoteRows(txn, 'transactions', userId, transactions);
      await _upsertRemoteRows(txn, 'budgets', userId, budgets);
    });
  }

  Future<void> _upsertRemoteRows(
    Transaction txn,
    String table,
    String userId,
    List<Map<String, dynamic>> rows,
  ) async {
    // Ghi is_deleted == 1 trước, sau đó mới đến is_deleted == 0 để tránh đụng partial unique index trên budgets.
    final sortedRows = List<Map<String, dynamic>>.from(rows)
      ..sort(
        (a, b) => ((b['is_deleted'] as int?) ?? 0).compareTo(
          (a['is_deleted'] as int?) ?? 0,
        ),
      );

    for (final raw in sortedRows) {
      final id = raw['id'] as String;
      final existing = await txn.query(
        table,
        columns: ['is_synced'],
        where: 'user_id = ? AND id = ?',
        whereArgs: [userId, id],
        limit: 1,
      );

      // Không ghi đè thay đổi cục bộ chưa sao lưu.
      if (existing.isNotEmpty && existing.first['is_synced'] == 0) {
        continue;
      }

      final row = Map<String, dynamic>.from(raw)
        ..['user_id'] = userId
        ..['is_synced'] = 1;

      if (existing.isNotEmpty) {
        // Dùng update thay vì ConflictAlgorithm.replace để không làm gãy PRAGMA foreign_keys = ON.
        await txn.update(
          table,
          row,
          where: 'user_id = ? AND id = ?',
          whereArgs: [userId, id],
        );
      } else {
        await txn.insert(table, row);
      }
    }
  }

  /// Đánh dấu bản ghi đã đồng bộ — khớp updated_at để tránh race condition.
  Future<int> markAsSynced({
    required Database db,
    required String table,
    required String userId,
    required String id,
    required int syncedUpdatedAt,
  }) async {
    return db.update(
      table,
      {'is_synced': 1},
      where: 'user_id = ? AND id = ? AND updated_at = ?',
      whereArgs: [userId, id, syncedUpdatedAt],
    );
  }

  /// Kiểm tra user đã có danh mục nào chưa (kể cả đã xóa mềm).
  Future<bool> hasAnyCategory(Database db, String userId) async {
    final res = await db.rawQuery(
      'SELECT 1 FROM categories WHERE user_id = ? LIMIT 1',
      [userId],
    );
    return res.isNotEmpty;
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
