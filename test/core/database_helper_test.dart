import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:spendwise/core/database/database_helper.dart';

void main() {
  late Database db;
  const userId = 'user_1';
  final helper = DatabaseHelper.instance;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    db = await helper.openAppDatabase(inMemoryDatabasePath);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedCategory({
    String id = 'default_an_uong',
    String type = 'expense',
    int isDeleted = 0,
    int isSynced = 1,
    int updatedAt = 1000,
  }) async {
    await db.insert('categories', {
      'user_id': userId,
      'id': id,
      'name': 'Ăn uống',
      'type': type,
      'icon': 'restaurant',
      'color_hex': '#EF4444',
      'is_default': 1,
      'updated_at': updatedAt,
      'is_deleted': isDeleted,
      'is_synced': isSynced,
    });
  }

  test(
    'bật PRAGMA foreign_keys = ON và chặn transaction không có category',
    () async {
      final fkResult = await db.rawQuery('PRAGMA foreign_keys');
      expect(fkResult.first.values.first, 1);

      expect(
        () => db.insert('transactions', {
          'user_id': userId,
          'id': 'tx_1',
          'category_id': 'non_existent',
          'type': 'expense',
          'amount': 50000.0,
          'note': 'Bún bò Huế',
          'occurred_at': 1000,
          'updated_at': 1000,
          'is_deleted': 0,
          'is_synced': 0,
        }),
        throwsA(isA<DatabaseException>()),
      );
    },
  );

  test(
    'partial unique index chặn trùng ngân sách tổng tháng khi is_deleted = 0',
    () async {
      await db.insert('budgets', {
        'user_id': userId,
        'id': 'b_1',
        'category_id': null,
        'month': '2026-12',
        'limit_amount': 5000000.0,
        'updated_at': 1000,
        'is_deleted': 0,
        'is_synced': 0,
      });

      // Thêm ngân sách tổng thứ 2 cùng tháng -> phải báo lỗi unique
      expect(
        () => db.insert('budgets', {
          'user_id': userId,
          'id': 'b_2',
          'category_id': null,
          'month': '2026-12',
          'limit_amount': 6000000.0,
          'updated_at': 1001,
          'is_deleted': 0,
          'is_synced': 0,
        }),
        throwsA(isA<DatabaseException>()),
      );

      // Xóa mềm b_1 thì tạo b_2 mới cùng tháng phải hợp lệ
      await db.update(
        'budgets',
        {'is_deleted': 1, 'updated_at': 1002},
        where: 'user_id = ? AND id = ?',
        whereArgs: [userId, 'b_1'],
      );
      await db.insert('budgets', {
        'user_id': userId,
        'id': 'b_2',
        'category_id': null,
        'month': '2026-12',
        'limit_amount': 6000000.0,
        'updated_at': 1003,
        'is_deleted': 0,
        'is_synced': 0,
      });

      final rows = await db.query(
        'budgets',
        where: 'user_id = ? AND month = ? AND is_deleted = 0',
        whereArgs: [userId, '2026-12'],
      );
      expect(rows.length, 1);
      expect(rows.first['id'], 'b_2');
    },
  );

  test('restoreBackup giữ is_deleted, ghi bản xóa trước và không đè is_synced = 0', () async {
    // Cục bộ có 1 danh mục đã sửa chưa đồng bộ (is_synced = 0)
    await seedCategory(id: 'cat_local', isSynced: 0, updatedAt: 2000);
    // Và 1 budget tổng đang active đã đồng bộ
    await db.insert('budgets', {
      'user_id': userId,
      'id': 'b_old',
      'category_id': null,
      'month': '2026-12',
      'limit_amount': 3000000.0,
      'updated_at': 1000,
      'is_deleted': 0,
      'is_synced': 1,
    });

    await helper.restoreBackup(
      db: db,
      userId: userId,
      categories: [
        {
          'id': 'cat_local',
          'name': 'Tên cũ từ server',
          'type': 'expense',
          'icon': 'restaurant',
          'color_hex': '#000000',
          'is_default': 0,
          'updated_at': 1000,
          'is_deleted': 0,
        },
        {
          'id': 'cat_deleted',
          'name': 'Danh mục đã xóa',
          'type': 'expense',
          'icon': 'movie',
          'color_hex': '#111111',
          'is_default': 0,
          'updated_at': 1500,
          'is_deleted': 1,
        },
      ],
      transactions: [],
      budgets: [
        // Cố tình đặt bản active (0) trước bản đã xóa (1) để kiểm chứng sorting
        {
          'id': 'b_new',
          'category_id': null,
          'month': '2026-12',
          'limit_amount': 4000000.0,
          'updated_at': 2000,
          'is_deleted': 0,
        },
        {
          'id': 'b_old',
          'category_id': null,
          'month': '2026-12',
          'limit_amount': 3000000.0,
          'updated_at': 1800,
          'is_deleted': 1,
        },
      ],
    );

    final localCat = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: ['cat_local'],
    );
    expect(localCat.first['name'], 'Ăn uống'); // không bị ghi đè
    expect(localCat.first['is_synced'], 0);

    final delCat = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: ['cat_deleted'],
    );
    expect(delCat.first['is_deleted'], 1); // giữ nguyên is_deleted

    final activeBudgets = await db.query(
      'budgets',
      where: 'user_id = ? AND is_deleted = 0',
      whereArgs: [userId],
    );
    expect(activeBudgets.length, 1);
    expect(activeBudgets.first['id'], 'b_new');
  });

  test(
    'markAsSynced chỉ cập nhật khi khớp updated_at (tránh race condition)',
    () async {
      await seedCategory(id: 'cat_1', isSynced: 0, updatedAt: 5000);

      // Gửi mốc thời gian cũ -> không cập nhật
      final updatedOld = await helper.markAsSynced(
        db: db,
        table: 'categories',
        userId: userId,
        id: 'cat_1',
        syncedUpdatedAt: 4000,
      );
      expect(updatedOld, 0);

      // Gửi đúng mốc -> cập nhật thành 1
      final updatedExact = await helper.markAsSynced(
        db: db,
        table: 'categories',
        userId: userId,
        id: 'cat_1',
        syncedUpdatedAt: 5000,
      );
      expect(updatedExact, 1);
    },
  );

  test('hasAnyCategory trả về true kể cả khi danh mục đã xóa mềm', () async {
    expect(await helper.hasAnyCategory(db, userId), false);

    await seedCategory(id: 'cat_soft_del', isDeleted: 1, isSynced: 1);

    expect(await helper.hasAnyCategory(db, userId), true);
  });
}
