class BudgetModel {
  const BudgetModel({
    required this.userId,
    required this.id,
    required this.month,
    this.categoryId,
    required this.limitAmount,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String userId;
  final String id;
  final String month; // Chuẩn "YYYY-MM" trong SQLite
  final String? categoryId; // null = ngân sách tổng tháng
  final double limitAmount;
  final int updatedAt;
  final bool isDeleted;
  final bool isSynced;

  bool get isTotalBudget => categoryId == null;

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      userId: map['user_id'] as String,
      id: map['id'] as String,
      month: map['month'] as String,
      categoryId: map['category_id'] as String?,
      limitAmount: (map['limit_amount'] as num).toDouble(),
      updatedAt: map['updated_at'] as int,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      isSynced: (map['is_synced'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'id': id,
      'month': month,
      'category_id': categoryId,
      'limit_amount': limitAmount,
      'updated_at': updatedAt,
      'is_deleted': isDeleted ? 1 : 0,
      'is_synced': isSynced ? 1 : 0,
    };
  }
}

/// Dữ liệu gộp để hiển thị thanh tiến trình ngân sách kèm số tiền đã chi.
class BudgetProgressItem {
  const BudgetProgressItem({
    required this.budget,
    required this.spentAmount,
    this.categoryName,
    this.categoryIcon,
    this.categoryColorHex,
  });

  final BudgetModel budget;
  final double spentAmount;
  final String? categoryName;
  final String? categoryIcon;
  final String? categoryColorHex;

  double get ratio =>
      budget.limitAmount <= 0 ? 0 : spentAmount / budget.limitAmount;

  double get remainingAmount => budget.limitAmount - spentAmount;

  bool get isWarning => ratio >= 0.8 && ratio < 1.0;
  bool get isExceeded => ratio >= 1.0;
}
