import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:spendwise/core/database/database_helper.dart';
import 'package:spendwise/features/budgets/data/budget_repository.dart';
import 'package:spendwise/features/categories/data/category_repository.dart';
import 'package:spendwise/features/transactions/data/transaction_repository.dart';

void main() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  const userId = 'user_test_1';
  late Database db;
  late CategoryRepository categoryRepo;
  late TransactionRepository txRepo;
  late BudgetRepository budgetRepo;

  setUp(() async {
    db = await DatabaseHelper.instance.openAppDatabase(inMemoryDatabasePath);
    categoryRepo = CategoryRepository(db);
    txRepo = TransactionRepository(db);
    budgetRepo = BudgetRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('SQLite & Repository rules', () {
    test(
      'PRAGMA foreign_keys = ON chặn giao dịch trỏ tới danh mục không tồn tại',
      () async {
        await expectLater(
          () => db.insert('transactions', {
            'user_id': userId,
            'id': 'tx_invalid',
            'category_id': 'non_existent_cat',
            'type': 'expense',
            'amount': 50000.0,
            'note': null,
            'occurred_at': DateTime(2026, 12, 10).millisecondsSinceEpoch,
            'updated_at': DateTime(2026, 12, 10).millisecondsSinceEpoch,
            'is_deleted': 0,
            'is_synced': 0,
          }),
          throwsA(isA<DatabaseException>()),
        );
      },
    );

    test(
      'TransactionRepository kiểm tra số tiền > 0 và khớp loại danh mục',
      () async {
        final expenseCat = await categoryRepo.createCategory(
          userId: userId,
          name: 'Ăn uống',
          type: 'expense',
          icon: 'restaurant',
          colorHex: '#EF5350',
        );

        await expectLater(
          () => txRepo.createTransaction(
            userId: userId,
            categoryId: expenseCat.id,
            type: 'expense',
            amount: 0,
            occurredAt: DateTime(2026, 12, 10).millisecondsSinceEpoch,
          ),
          throwsArgumentError,
        );

        await expectLater(
          () => txRepo.createTransaction(
            userId: userId,
            categoryId: expenseCat.id,
            type: 'income',
            amount: 100000,
            occurredAt: DateTime(2026, 12, 10).millisecondsSinceEpoch,
          ),
          throwsArgumentError,
        );
      },
    );

    test(
      'Xóa mềm danh mục vẫn giữ tên danh mục khi JOIN lịch sử giao dịch',
      () async {
        final cat = await categoryRepo.createCategory(
          userId: userId,
          name: 'Cà phê',
          type: 'expense',
          icon: 'restaurant',
          colorHex: '#8D6E63',
        );
        await txRepo.createTransaction(
          userId: userId,
          categoryId: cat.id,
          type: 'expense',
          amount: 35000,
          note: 'Bạc xỉu',
          occurredAt: DateTime(2026, 12, 15).millisecondsSinceEpoch,
        );

        await categoryRepo.softDeleteCategory(userId, cat.id);

        final activeCats = await categoryRepo.getActiveCategories(userId);
        expect(activeCats, isEmpty);

        final txs = await txRepo.getTransactionsWithCategory(userId);
        expect(txs, hasLength(1));
        expect(txs.first.categoryName, 'Cà phê');
        expect(txs.first.isCategoryDeleted, isTrue);
      },
    );

    test('Partial unique index chặn trùng ngân sách tổng tháng (category_id = NULL)', () async {
      const month = '2026-12';
      final now = DateTime(2026, 12, 1).millisecondsSinceEpoch;

      await db.insert('budgets', {
        'user_id': userId,
        'id': 'b1',
        'category_id': null,
        'month': month,
        'limit_amount': 5000000.0,
        'updated_at': now,
        'is_deleted': 0,
        'is_synced': 0,
      });

      await expectLater(
        () => db.insert('budgets', {
          'user_id': userId,
          'id': 'b2',
          'category_id': null,
          'month': month,
          'limit_amount': 6000000.0,
          'updated_at': now,
          'is_deleted': 0,
          'is_synced': 0,
        }),
        throwsA(isA<DatabaseException>()),
      );
    });

    test('BudgetRepository tính đúng chi tiêu thực tế (bỏ qua giao dịch đã xóa mềm)', () async {
      final cat = await categoryRepo.createCategory(
        userId: userId,
        name: 'Đi lại',
        type: 'expense',
        icon: 'directions_car',
        colorHex: '#42A5F5',
      );
      final tx1 = await txRepo.createTransaction(
        userId: userId,
        categoryId: cat.id,
        type: 'expense',
        amount: 200000,
        occurredAt: DateTime(2026, 12, 5).millisecondsSinceEpoch,
      );
      await txRepo.createTransaction(
        userId: userId,
        categoryId: cat.id,
        type: 'expense',
        amount: 300000,
        occurredAt: DateTime(2026, 12, 8).millisecondsSinceEpoch,
      );
      await txRepo.softDeleteTransaction(userId, tx1.id);

      await budgetRepo.upsertBudget(
        userId: userId,
        monthKey: '2026-12',
        categoryId: null,
        limitAmount: 1000000,
      );
      // Upsert lần 2 phải cập nhật thay vì nhân đôi
      await budgetRepo.upsertBudget(
        userId: userId,
        monthKey: '2026-12',
        categoryId: null,
        limitAmount: 1200000,
      );

      final items = await budgetRepo.getBudgetProgressByMonth(
        userId,
        '2026-12',
      );
      expect(items, hasLength(1));
      expect(items.first.budget.limitAmount, 1200000);
      expect(items.first.spentAmount, 300000);
    });

    test('restoreBackup giữ nguyên is_deleted và không ghi đè bản ghi is_synced = 0', () async {
      final localCat = await categoryRepo.createCategory(
        userId: userId,
        name: 'Tên local chưa sync',
        type: 'expense',
        icon: 'category',
        colorHex: '#78909C',
      );
      final now = DateTime(2026, 12, 20).millisecondsSinceEpoch;

      await DatabaseHelper.instance.restoreBackup(
        db: db,
        userId: userId,
        categories: [
          {
            'id': localCat.id,
            'name': 'Tên cũ trên cloud',
            'type': 'expense',
            'icon': 'category',
            'color_hex': '#78909C',
            'is_default': 0,
            'updated_at': now - 1000,
            'is_deleted': 0,
          },
          {
            'id': 'cat_deleted_cloud',
            'name': 'Đã xóa trên cloud',
            'type': 'expense',
            'icon': 'movie',
            'color_hex': '#AB47BC',
            'is_default': 0,
            'updated_at': now,
            'is_deleted': 1,
          },
        ],
        transactions: const [],
        budgets: const [],
      );

      final activeCats = await categoryRepo.getActiveCategories(userId);
      expect(activeCats.map((c) => c.id), [localCat.id]);
      expect(activeCats.first.name, 'Tên local chưa sync');

      final deletedRow = await db.query(
        'categories',
        where: 'user_id = ? AND id = ?',
        whereArgs: [userId, 'cat_deleted_cloud'],
      );
      expect(deletedRow.first['is_deleted'], 1);
    });

    test(
      'markAsSynced chỉ cập nhật khi updated_at khớp (tránh race condition)',
      () async {
        final cat = await categoryRepo.createCategory(
          userId: userId,
          name: 'Học tập',
          type: 'expense',
          icon: 'school',
          colorHex: '#5C6BC0',
        );

        final missed = await DatabaseHelper.instance.markAsSynced(
          db: db,
          table: 'categories',
          userId: userId,
          id: cat.id,
          syncedUpdatedAt: cat.updatedAt - 1,
        );
        expect(missed, 0);

        final updated = await DatabaseHelper.instance.markAsSynced(
          db: db,
          table: 'categories',
          userId: userId,
          id: cat.id,
          syncedUpdatedAt: cat.updatedAt,
        );
        expect(updated, 1);
      },
    );
  });
}
