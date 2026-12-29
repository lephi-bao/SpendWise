import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../budgets/presentation/budget_providers.dart';
import '../../transactions/presentation/transaction_providers.dart';

class CategoryStat {
  const CategoryStat({
    required this.categoryId,
    required this.name,
    required this.icon,
    required this.colorHex,
    required this.amount,
    required this.ratio,
    required this.isCategoryDeleted,
  });

  final String categoryId;
  final String name;
  final String icon;
  final String colorHex;
  final double amount;
  final double ratio;
  final bool isCategoryDeleted;
}

class MonthlyStats {
  const MonthlyStats({
    required this.totalIncome,
    required this.totalExpense,
    required this.expenseByCategory,
    required this.incomeByCategory,
  });

  final double totalIncome;
  final double totalExpense;
  final List<CategoryStat> expenseByCategory;
  final List<CategoryStat> incomeByCategory;

  double get netBalance => totalIncome - totalExpense;
}

final monthlyStatsProvider = FutureProvider<MonthlyStats>((ref) async {
  final selectedMonth = ref.watch(selectedMonthProvider);
  final items = await ref.watch(transactionsListProvider.future);

  double totalIncome = 0;
  double totalExpense = 0;

  final expenseMap = <String, _MutableCatStat>{};
  final incomeMap = <String, _MutableCatStat>{};

  for (final item in items) {
    final tx = item.transaction;
    final d = DateTime.fromMillisecondsSinceEpoch(tx.occurredAt);
    if (d.year != selectedMonth.year || d.month != selectedMonth.month) {
      continue;
    }

    final targetMap = tx.type == 'expense' ? expenseMap : incomeMap;
    if (tx.type == 'expense') {
      totalExpense += tx.amount;
    } else {
      totalIncome += tx.amount;
    }

    final existing = targetMap[tx.categoryId];
    if (existing != null) {
      existing.amount += tx.amount;
    } else {
      targetMap[tx.categoryId] = _MutableCatStat(
        categoryId: tx.categoryId,
        name: item.categoryName,
        icon: item.categoryIcon,
        colorHex: item.categoryColorHex,
        amount: tx.amount,
        isCategoryDeleted: item.isCategoryDeleted,
      );
    }
  }

  List<CategoryStat> buildList(Map<String, _MutableCatStat> map, double total) {
    final list = map.values
        .map(
          (s) => CategoryStat(
            categoryId: s.categoryId,
            name: s.name,
            icon: s.icon,
            colorHex: s.colorHex,
            amount: s.amount,
            ratio: total <= 0 ? 0 : s.amount / total,
            isCategoryDeleted: s.isCategoryDeleted,
          ),
        )
        .toList();
    list.sort((a, b) => b.amount.compareTo(a.amount));
    return list;
  }

  return MonthlyStats(
    totalIncome: totalIncome,
    totalExpense: totalExpense,
    expenseByCategory: buildList(expenseMap, totalExpense),
    incomeByCategory: buildList(incomeMap, totalIncome),
  );
});

class _MutableCatStat {
  _MutableCatStat({
    required this.categoryId,
    required this.name,
    required this.icon,
    required this.colorHex,
    required this.amount,
    required this.isCategoryDeleted,
  });

  final String categoryId;
  final String name;
  final String icon;
  final String colorHex;
  double amount;
  final bool isCategoryDeleted;
}

//Gom nhóm dữ liệu thu/chi theo tháng đang chọn và từng danh mục
