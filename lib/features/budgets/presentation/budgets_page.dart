import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/format_utils.dart';
import '../domain/budget_model.dart';
import 'budget_form_sheet.dart';
import 'budget_providers.dart';

class BudgetsPage extends ConsumerWidget {
  const BudgetsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedMonth = ref.watch(selectedMonthProvider);
    final budgetsAsync = ref.watch(budgetProgressProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ngân sách'),
        actions: [
          IconButton(
            tooltip: isDark
                ? 'Chuyển sang giao diện sáng'
                : 'Chuyển sang giao diện tối',
            icon: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            ),
            onPressed: () =>
                ref.read(themeModeProvider.notifier).toggle(isDark),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showBudgetFormSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Đặt hạn mức'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  onPressed: () =>
                      ref.read(selectedMonthProvider.notifier).previousMonth(),
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  'Tháng ${AppDateUtils.toDisplayMonth(selectedMonth)}',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                IconButton(
                  onPressed: () =>
                      ref.read(selectedMonthProvider.notifier).nextMonth(),
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
          ),
          Expanded(
            child: budgetsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Lỗi tải ngân sách: $e'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => ref.invalidate(budgetProgressProvider),
                      child: const Text('Thử lại'),
                    ),
                  ],
                ),
              ),
              data: (items) {
                if (items.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            size: 56,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Chưa đặt ngân sách cho tháng này',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Nhấn "Đặt hạn mức" để theo dõi chi tiêu tổng hoặc theo từng danh mục.',
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) =>
                      _BudgetCard(item: items[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetCard extends ConsumerWidget {
  const _BudgetCard({required this.item});

  final BudgetProgressItem item;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa ngân sách?'),
        content: const Text('Ngân sách này sẽ bị ẩn khỏi tháng hiện tại.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final repo = await ref.read(budgetRepositoryProvider.future);
    await repo.softDeleteBudget(item.budget.userId, item.budget.id);
    ref.invalidate(budgetProgressProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTotal = item.budget.isTotalBudget;
    final colorScheme = Theme.of(context).colorScheme;
    final progressColor = item.isExceeded
        ? colorScheme.error
        : item.isWarning
        ? Colors.orange
        : colorScheme.primary;
    final percent = (item.ratio * 100).toStringAsFixed(0);

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showBudgetFormSheet(context, initialBudget: item.budget),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor:
                        (isTotal
                                ? colorScheme.primary
                                : FormatUtils.parseColor(
                                    item.categoryColorHex ?? '#0F766E',
                                  ))
                            .withValues(alpha: 0.15),
                    child: Icon(
                      isTotal
                          ? Icons.account_balance_wallet
                          : FormatUtils.parseIcon(
                              item.categoryIcon ?? 'category',
                            ),
                      color: isTotal
                          ? colorScheme.primary
                          : FormatUtils.parseColor(
                              item.categoryColorHex ?? '#0F766E',
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isTotal
                              ? 'Ngân sách tổng tháng'
                              : (item.categoryName ?? 'Danh mục'),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          'Đã chi ${FormatUtils.formatCurrency(item.spentAmount)} / ${FormatUtils.formatCurrency(item.budget.limitAmount)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 20),
                    onPressed: () => _confirmDelete(context, ref),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: item.ratio.clamp(0.0, 1.0),
                  minHeight: 8,
                  color: progressColor,
                  backgroundColor: progressColor.withValues(alpha: 0.15),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.isExceeded
                        ? 'Vượt hạn mức ${FormatUtils.formatCurrency(item.remainingAmount.abs())}'
                        : 'Còn lại ${FormatUtils.formatCurrency(item.remainingAmount)}',
                    style: TextStyle(
                      color: progressColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    '$percent%',
                    style: TextStyle(
                      color: progressColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
