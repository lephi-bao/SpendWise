import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/format_utils.dart';
import '../domain/transaction_model.dart';
import 'transaction_form_sheet.dart';
import 'transaction_providers.dart';

class TransactionDetailPage extends ConsumerWidget {
  const TransactionDetailPage({super.key, required this.item});

  final TransactionWithCategory item;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Xóa giao dịch?'),
        content: const Text(
          'Giao dịch này sẽ được xóa mềm và ẩn khỏi danh sách.',
        ),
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
    final repo = await ref.read(transactionRepositoryProvider.future);
    await repo.softDeleteTransaction(
      item.transaction.userId,
      item.transaction.id,
    );
    ref.invalidate(transactionsListProvider);
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tx = item.transaction;
    final isExpense = tx.type == 'expense';
    final color = FormatUtils.parseColor(item.categoryColorHex);
    final amountColor = isExpense
        ? Theme.of(context).colorScheme.error
        : Colors.green;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết giao dịch'),
        actions: [
          IconButton(
            tooltip: 'Sửa',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () async {
              final updated = await showTransactionFormSheet(
                context,
                initialTransaction: tx,
              );
              if (updated == true && context.mounted) {
                Navigator.of(context).pop();
              }
            },
          ),
          IconButton(
            tooltip: 'Xóa',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _confirmDelete(context, ref),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Hero(
                  tag: 'tx_icon_${tx.id}',
                  child: CircleAvatar(
                    radius: 28,
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Icon(
                      FormatUtils.parseIcon(item.categoryIcon),
                      size: 28,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  item.categoryName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  '${isExpense ? '-' : '+'}${FormatUtils.formatCurrency(tx.amount)}',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: amountColor,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Divider(height: 32),
                _DetailRow(
                  label: 'Loại',
                  value: isExpense ? 'Chi tiêu' : 'Thu nhập',
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  label: 'Ngày',
                  value: FormatUtils.formatDate(tx.occurredAt),
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  label: 'Ghi chú',
                  value: tx.note?.isNotEmpty == true ? tx.note! : 'Không có',
                ),
                const SizedBox(height: 12),
                _DetailRow(
                  label: 'Đồng bộ',
                  value: tx.isSynced ? 'Đã sao lưu' : 'Chưa sao lưu',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

// Màn hình chi tiết có hiệu ứng Hero cùng nút Sửa và Xóa mềm
