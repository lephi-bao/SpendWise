import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/utils/app_date_utils.dart';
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
  final repo = await ref.watch(budgetRepositoryProvider.future);
  return repo.getBudgetProgressByMonth(userId, monthKey);
});
