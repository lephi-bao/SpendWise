class TransactionModel {
  const TransactionModel({
    required this.userId,
    required this.id,
    required this.categoryId,
    required this.type,
    required this.amount,
    this.note,
    required this.occurredAt,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String userId;
  final String id;
  final String categoryId;
  final String type; // 'income' | 'expense'
  final double amount;
  final String? note;
  final int occurredAt;
  final int updatedAt;
  final bool isDeleted;
  final bool isSynced;

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      userId: map['user_id'] as String,
      id: map['id'] as String,
      categoryId: map['category_id'] as String,
      type: map['type'] as String,
      amount: (map['amount'] as num).toDouble(),
      note: map['note'] as String?,
      occurredAt: map['occurred_at'] as int,
      updatedAt: map['updated_at'] as int,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      isSynced: (map['is_synced'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'id': id,
      'category_id': categoryId,
      'type': type,
      'amount': amount,
      'note': note,
      'occurred_at': occurredAt,
      'updated_at': updatedAt,
      'is_deleted': isDeleted ? 1 : 0,
      'is_synced': isSynced ? 1 : 0,
    };
  }
}

/// Dùng cho Lịch sử giao dịch & Thống kê (JOIN với categories, kể cả danh mục đã xóa mềm).
class TransactionWithCategory {
  const TransactionWithCategory({
    required this.transaction,
    required this.categoryName,
    required this.categoryIcon,
    required this.categoryColorHex,
    required this.isCategoryDeleted,
  });

  final TransactionModel transaction;
  final String categoryName;
  final String categoryIcon;
  final String categoryColorHex;
  final bool isCategoryDeleted;

  factory TransactionWithCategory.fromJoinedMap(Map<String, dynamic> map) {
    return TransactionWithCategory(
      transaction: TransactionModel.fromMap(map),
      categoryName: map['category_name'] as String,
      categoryIcon: map['category_icon'] as String,
      categoryColorHex: map['category_color_hex'] as String,
      isCategoryDeleted: (map['category_is_deleted'] as int? ?? 0) == 1,
    );
  }
}
