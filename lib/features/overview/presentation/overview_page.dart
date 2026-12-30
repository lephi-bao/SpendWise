import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
              Card(
                color: Theme.of(context).colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Số dư tháng ${AppDateUtils.toDisplayMonth(now)}',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        FormatUtils.formatCurrency(balance),
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _SummaryMini(
                              label: 'Thu nhập',
                              amount: monthIncome,
                              color: Colors.green,
                              icon: Icons.arrow_upward,
                            ),
                          ),
                          Expanded(
                            child: _SummaryMini(
                              label: 'Chi tiêu',
                              amount: monthExpense,
                              color: Theme.of(context).colorScheme.error,
                              icon: Icons.arrow_downward,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Giao dịch gần đây',
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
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
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: color.withValues(alpha: 0.15),
                        child: Icon(
                          FormatUtils.parseIcon(item.categoryIcon),
                          color: color,
                        ),
                      ),
                      title: Text(item.categoryName),
                      subtitle: Text(FormatUtils.formatDate(tx.occurredAt)),
                      trailing: Text(
                        '${isExpense ? '-' : '+'}${FormatUtils.formatCurrency(tx.amount)}',
                        style: TextStyle(
                          color: isExpense
                              ? Theme.of(context).colorScheme.error
                              : Colors.green,
                          fontWeight: FontWeight.bold,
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
    required this.color,
    required this.icon,
  });

  final String label;
  final double amount;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              Text(
                FormatUtils.formatCurrency(amount),
                style: TextStyle(color: color, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
