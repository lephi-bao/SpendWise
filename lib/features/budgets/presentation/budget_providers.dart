import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../transactions/presentation/transaction_providers.dart';
import '../data/budget_repository.dart';
import '../domain/budget_model.dart';

class SelectedMonthNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, 1);
  }

  void previousMonth() {
    state = DateTime(state.year, state.month - 1, 1);
  }

  void nextMonth() {
    state = DateTime(state.year, state.month + 1, 1);
  }
}

final selectedMonthProvider = NotifierProvider<SelectedMonthNotifier, DateTime>(
  SelectedMonthNotifier.new,
);

final budgetRepositoryProvider = FutureProvider<BudgetRepository>((ref) async {
  final db = await ref.watch(databaseProvider.future);
  return BudgetRepository(db);
});

final budgetProgressProvider = FutureProvider<List<BudgetProgressItem>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  final selectedMonth = ref.watch(selectedMonthProvider);
  final monthKey = AppDateUtils.toMonthKey(selectedMonth);
  // Tự tải lại ngân sách mỗi khi danh sách giao dịch thay đổi (thêm/sửa/xóa)
  await ref.watch(transactionsListProvider.future);
  final repo = await ref.watch(budgetRepositoryProvider.future);
  return repo.getBudgetProgressByMonth(userId, monthKey);
});

/// Kiểm tra và bắn thông báo vượt 80% / 100% cho ngân sách tổng tháng
/// và ngân sách đúng danh mục (nếu [categoryId] khác null) trong tháng [monthKey].
Future<void> checkBudgetAlerts({
  required BudgetRepository budgetRepo,
  required String userId,
  required String monthKey,
  String? categoryId,
}) async {
  if (kIsWeb) return;
  try {
    final items = await budgetRepo.getBudgetProgressByMonth(userId, monthKey);
    for (final item in items) {
      final b = item.budget;
      final isMatched =
          b.isTotalBudget || (categoryId != null && b.categoryId == categoryId);
      if (!isMatched) continue;

      await NotificationService.instance.checkAndNotifyBudgetThreshold(
        userId: userId,
        budgetId: b.id,
        budgetName: b.isTotalBudget
            ? 'Ngân sách tổng'
            : (item.categoryName ?? 'Danh mục'),
        month: b.month,
        spent: item.spentAmount,
        limit: b.limitAmount,
      );
    }
  } catch (e) {
    debugPrint('Lỗi kiểm tra cảnh báo ngân sách: $e');
  }
}
