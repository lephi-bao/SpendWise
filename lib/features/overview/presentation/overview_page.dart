import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/theme_provider.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/format_utils.dart';
import '../../transactions/presentation/transaction_form_sheet.dart';
import '../../transactions/presentation/transaction_providers.dart';

class OverviewPage extends ConsumerWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transactionsAsync = ref.watch(transactionsListProvider);
    final theme = Theme.of(context);
    final swColors = context.swColors;
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tổng quan'),
        actions: [
          IconButton(
            tooltip: 'Tỷ giá ngoại tệ',
            icon: const Icon(Icons.currency_exchange_outlined),
            onPressed: () => context.push(AppRoutes.exchangeRate),
          ),
          IconButton(
            tooltip: 'Quản lý danh mục',
            icon: const Icon(Icons.category_outlined),
            onPressed: () => context.push(AppRoutes.categories),
          ),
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
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Cài đặt',
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTransactionFormSheet(context),
        icon: const Icon(Icons.add),
        label: const Text('Ghi chép'),
      ),
      body: transactionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Lỗi tải tổng quan: $e'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => ref.invalidate(transactionsListProvider),
                child: const Text('Thử lại'),
              ),
            ],
          ),
        ),
        data: (items) {
          double monthIncome = 0;
          double monthExpense = 0;

          final monthItems = items.where((item) {
            final d = DateTime.fromMillisecondsSinceEpoch(
              item.transaction.occurredAt,
            );
            return d.year == now.year && d.month == now.month;
          }).toList();

          for (final item in monthItems) {
            if (item.transaction.type == 'income') {
              monthIncome += item.transaction.amount;
            } else {
              monthExpense += item.transaction.amount;
            }
          }

          final balance = monthIncome - monthExpense;
          final recent = items.take(5).toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: swColors.heroSurface,
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Số dư tháng ${AppDateUtils.toDisplayMonth(now)}',
                      style: TextStyle(
                        color: swColors.heroMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        FormatUtils.formatCurrency(balance),
                        style: theme.textTheme.displaySmall?.copyWith(
                          color: swColors.heroOnSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Divider(color: swColors.heroDivider, height: 1),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryMini(
                            label: 'Thu nhập',
                            amount: monthIncome,
                            iconColor: swColors.incomeOnHero,
                            iconBg: swColors.incomeOnHeroBg,
                            labelColor: swColors.heroMuted,
                            amountColor: swColors.heroOnSurface,
                            icon: Icons.arrow_downward,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 1,
                          height: 34,
                          color: swColors.heroDivider,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SummaryMini(
                            label: 'Chi tiêu',
                            amount: monthExpense,
                            iconColor: swColors.expenseOnHero,
                            iconBg: swColors.expenseOnHeroBg,
                            labelColor: swColors.heroMuted,
                            amountColor: swColors.heroOnSurface,
                            icon: Icons.arrow_upward,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Giao dịch gần đây',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              if (recent.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'Chưa có giao dịch nào. Nhấn "Ghi chép" để bắt đầu.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              else
                ...recent.map((item) {
                  final tx = item.transaction;
                  final isExpense = tx.type == 'expense';
                  final color = FormatUtils.parseColor(item.categoryColorHex);
                  final tone = AppColors.categoryToneFor(color, isDark: isDark);
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: tone.background,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          FormatUtils.parseIcon(item.categoryIcon),
                          color: tone.foreground,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        item.categoryName,
                        style: theme.textTheme.titleSmall,
                      ),
                      subtitle: Text(
                        FormatUtils.formatDate(tx.occurredAt),
                        style: theme.textTheme.bodySmall,
                      ),
                      trailing: Text(
                        '${isExpense ? '-' : '+'}${FormatUtils.formatCurrency(tx.amount)}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: isExpense
                              ? theme.colorScheme.error
                              : swColors.income,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryMini extends StatelessWidget {
  const _SummaryMini({
    required this.label,
    required this.amount,
    required this.iconColor,
    required this.iconBg,
    required this.labelColor,
    required this.amountColor,
    required this.icon,
  });

  final String label;
  final double amount;
  final Color iconColor;
  final Color iconBg;
  final Color labelColor;
  final Color amountColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
          child: Icon(icon, size: 15, color: iconColor),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: labelColor, fontSize: 11)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  FormatUtils.formatCurrency(amount),
                  style: TextStyle(
                    color: amountColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
