import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/app_date_utils.dart';
import '../domain/budget_model.dart';

class BudgetRepository {
  BudgetRepository(this._db);

  final Database _db;
  static const _uuid = Uuid();

  /// Lấy toàn bộ ngân sách còn hoạt động của một tháng ("YYYY-MM"),
  /// kèm số tiền chi tiêu thực tế tính từ bảng transactions.
  Future<List<BudgetProgressItem>> getBudgetProgressByMonth(
    String userId,
    String monthKey,
  ) async {
    final parts = monthKey.split('-');
    final year = int.parse(parts[0]);
    final month = int.parse(parts[1]);
    final startMs = DateTime(year, month, 1).millisecondsSinceEpoch;
    final endMs = DateTime(year, month + 1, 1).millisecondsSinceEpoch - 1;

    final budgetRows = await _db.rawQuery(
      '''
      SELECT
        b.*,
        c.name AS category_name,
        c.icon AS category_icon,
        c.color_hex AS category_color_hex
      FROM budgets b
      LEFT JOIN categories c
        ON c.user_id = b.user_id AND c.id = b.category_id
      WHERE b.user_id = ?
        AND b.month = ?
        AND b.is_deleted = 0
      ORDER BY (b.category_id IS NULL) DESC, c.name ASC
    ''',
      [userId, monthKey],
    );

    final expenseRows = await _db.rawQuery(
      '''
      SELECT category_id, SUM(amount) AS total
      FROM transactions
      WHERE user_id = ?
        AND type = 'expense'
        AND is_deleted = 0
        AND occurred_at >= ?
        AND occurred_at <= ?
      GROUP BY category_id
    ''',
      [userId, startMs, endMs],
    );

    double totalSpent = 0;
    final spentByCategory = <String, double>{};
    for (final row in expenseRows) {
      final catId = row['category_id'] as String;
      final sum = (row['total'] as num?)?.toDouble() ?? 0;
      spentByCategory[catId] = sum;
      totalSpent += sum;
    }

    return budgetRows.map((row) {
      final budget = BudgetModel.fromMap(row);
      final spent = budget.isTotalBudget
          ? totalSpent
          : (spentByCategory[budget.categoryId] ?? 0);
      return BudgetProgressItem(
        budget: budget,
        spentAmount: spent,
        categoryName: row['category_name'] as String?,
        categoryIcon: row['category_icon'] as String?,
        categoryColorHex: row['category_color_hex'] as String?,
      );
    }).toList();
  }

  /// Tạo mới hoặc cập nhật nếu đã tồn tại ngân sách đang hoạt động cùng tháng + danh mục.
  Future<void> upsertBudget({
    required String userId,
    required String monthKey,
    String? categoryId,
    required double limitAmount,
  }) async {
    if (limitAmount <= 0) {
      throw ArgumentError('Hạn mức ngân sách phải lớn hơn 0.');
    }

    final existing = categoryId == null
        ? await _db.query(
            'budgets',
            where: 'user_id = ? AND month = ? AND category_id IS NULL AND is_deleted = 0',
            whereArgs: [userId, monthKey],
            limit: 1,
          )
        : await _db.query(
            'budgets',
            where: 'user_id = ? AND month = ? AND category_id = ? AND is_deleted = 0',
            whereArgs: [userId, monthKey, categoryId],
            limit: 1,
          );

    final now = AppDateUtils.nowMs();
    if (existing.isNotEmpty) {
      final id = existing.first['id'] as String;
      await _db.update(
        'budgets',
        {'limit_amount': limitAmount, 'updated_at': now, 'is_synced': 0},
        where: 'user_id = ? AND id = ?',
        whereArgs: [userId, id],
      );
      return;
    }

    final budget = BudgetModel(
      userId: userId,
      id: _uuid.v4(),
      month: monthKey,
      categoryId: categoryId,
      limitAmount: limitAmount,
      updatedAt: now,
      isDeleted: false,
      isSynced: false,
    );
    await _db.insert('budgets', budget.toMap());
  }

  Future<void> softDeleteBudget(String userId, String id) async {
    await _db.update(
      'budgets',
      {'is_deleted': 1, 'updated_at': AppDateUtils.nowMs(), 'is_synced': 0},
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, id],
    );
  }
}
