import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/utils/app_date_utils.dart';
import '../domain/transaction_model.dart';

class TransactionRepository {
  TransactionRepository(this._db);

  final Database _db;
  static const _uuid = Uuid();

  /// Lấy danh sách giao dịch chưa xóa mềm, JOIN đầy đủ bảng categories
  /// (không lọc categories.is_deleted để không mất tên danh mục cũ).
  Future<List<TransactionWithCategory>> getTransactionsWithCategory(
    String userId, {
    int? startMs,
    int? endMs,
  }) async {
    final where = StringBuffer('t.user_id = ? AND t.is_deleted = 0');
    final args = <Object>[userId];

    if (startMs != null) {
      where.write(' AND t.occurred_at >= ?');
      args.add(startMs);
    }
    if (endMs != null) {
      where.write(' AND t.occurred_at <= ?');
      args.add(endMs);
    }

    final rows = await _db.rawQuery('''
      SELECT
        t.*,
        c.name AS category_name,
        c.icon AS category_icon,
        c.color_hex AS category_color_hex,
        c.is_deleted AS category_is_deleted
      FROM transactions t
      INNER JOIN categories c
        ON c.user_id = t.user_id AND c.id = t.category_id
      WHERE $where
      ORDER BY t.occurred_at DESC, t.updated_at DESC
    ''', args);

    return rows.map(TransactionWithCategory.fromJoinedMap).toList();
  }

  /// Kiểm tra ràng buộc domain: số tiền > 0 và transaction.type == category.type.
  Future<void> _validateTransaction({
    required String userId,
    required String categoryId,
    required String type,
    required double amount,
  }) async {
    if (amount <= 0) {
      throw ArgumentError('Số tiền phải lớn hơn 0.');
    }
    final catRows = await _db.query(
      'categories',
      columns: ['type'],
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, categoryId],
      limit: 1,
    );
    if (catRows.isEmpty) {
      throw StateError('Danh mục không tồn tại.');
    }
    final categoryType = catRows.first['type'] as String;
    if (categoryType != type) {
      throw ArgumentError(
        'Loại giao dịch ($type) không khớp với loại danh mục ($categoryType).',
      );
    }
  }

  Future<TransactionModel> createTransaction({
    required String userId,
    required String categoryId,
    required String type,
    required double amount,
    String? note,
    required int occurredAt,
  }) async {
    await _validateTransaction(
      userId: userId,
      categoryId: categoryId,
      type: type,
      amount: amount,
    );

    final tx = TransactionModel(
      userId: userId,
      id: _uuid.v4(),
      categoryId: categoryId,
      type: type,
      amount: amount,
      note: note?.trim().isEmpty == true ? null : note?.trim(),
      occurredAt: occurredAt,
      updatedAt: AppDateUtils.nowMs(),
      isDeleted: false,
      isSynced: false,
    );
    await _db.insert('transactions', tx.toMap());
    return tx;
  }

  Future<void> updateTransaction(TransactionModel tx) async {
    await _validateTransaction(
      userId: tx.userId,
      categoryId: tx.categoryId,
      type: tx.type,
      amount: tx.amount,
    );

    await _db.update(
      'transactions',
      {
        'category_id': tx.categoryId,
        'type': tx.type,
        'amount': tx.amount,
        'note': tx.note?.trim().isEmpty == true ? null : tx.note?.trim(),
        'occurred_at': tx.occurredAt,
        'updated_at': AppDateUtils.nowMs(),
        'is_synced': 0,
      },
      where: 'user_id = ? AND id = ?',
      whereArgs: [tx.userId, tx.id],
    );
  }

  Future<void> softDeleteTransaction(String userId, String id) async {
    await _db.update(
      'transactions',
      {'is_deleted': 1, 'updated_at': AppDateUtils.nowMs(), 'is_synced': 0},
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, id],
    );
  }
}
