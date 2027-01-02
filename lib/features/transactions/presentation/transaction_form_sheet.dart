import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/utils/format_utils.dart';
import '../../categories/presentation/category_providers.dart';
import '../domain/transaction_model.dart';
import 'transaction_providers.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../budgets/presentation/budget_providers.dart';

Future<bool?> showTransactionFormSheet(
  BuildContext context, {
  TransactionModel? initialTransaction,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) =>
        _TransactionFormSheet(initialTransaction: initialTransaction),
  );
}

class _TransactionFormSheet extends ConsumerStatefulWidget {
  const _TransactionFormSheet({this.initialTransaction});

  final TransactionModel? initialTransaction;

  @override
  ConsumerState<_TransactionFormSheet> createState() =>
      _TransactionFormSheetState();
}

class _TransactionFormSheetState extends ConsumerState<_TransactionFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  late String _selectedType;
  String? _selectedCategoryId;
  late DateTime _selectedDate;
  bool _isSaving = false;

  bool get _isEditing => widget.initialTransaction != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.initialTransaction;
    _selectedType = tx?.type ?? 'expense';
    _selectedCategoryId = tx?.categoryId;
    _selectedDate = tx != null
        ? DateTime.fromMillisecondsSinceEpoch(tx.occurredAt)
        : DateTime.now();
    _amountController = TextEditingController(
      text: tx != null ? tx.amount.toStringAsFixed(0) : '',
    );
    _noteController = TextEditingController(text: tx?.note ?? '');
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Vui lòng chọn danh mục.')));
      return;
    }

    setState(() => _isSaving = true);
    try {
      final rawAmount = _amountController.text.replaceAll(',', '').trim();
      final amount = double.parse(rawAmount);
      final userId = ref.read(currentUserIdProvider);
      final repo = await ref.read(transactionRepositoryProvider.future);
      // <-- Thêm dòng 1:
      final budgetRepo = await ref.read(budgetRepositoryProvider.future);

      if (_isEditing) {
        final old = widget.initialTransaction!;
        await repo.updateTransaction(
          TransactionModel(
            userId: old.userId,
            id: old.id,
            categoryId: _selectedCategoryId!,
            type: _selectedType,
            amount: amount,
            note: _noteController.text,
            occurredAt: _selectedDate.millisecondsSinceEpoch,
            updatedAt: old.updatedAt,
            isDeleted: old.isDeleted,
            isSynced: false,
          ),
        );
      } else {
        await repo.createTransaction(
          userId: userId,
          categoryId: _selectedCategoryId!,
          type: _selectedType,
          amount: amount,
          note: _noteController.text,
          occurredAt: _selectedDate.millisecondsSinceEpoch,
        );
      }

      ref.invalidate(transactionsListProvider);

      // <-- Thêm đoạn 2:
      if (_selectedType == 'expense') {
        await checkBudgetAlerts(
          budgetRepo: budgetRepo,
          userId: _isEditing ? widget.initialTransaction!.userId : userId,
          monthKey: AppDateUtils.toMonthKey(_selectedDate),
          categoryId: _selectedCategoryId,
        );
      }

      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Không thể lưu giao dịch: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoriesAsync = ref.watch(
      activeCategoriesByTypeProvider(_selectedType),
    );
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, bottomInset + 20),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'Sửa giao dịch' : 'Thêm giao dịch mới',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'expense',
                    label: Text('Chi tiêu'),
                    icon: Icon(Icons.arrow_downward),
                  ),
                  ButtonSegment(
                    value: 'income',
                    label: Text('Thu nhập'),
                    icon: Icon(Icons.arrow_upward),
                  ),
                ],
                selected: {_selectedType},
                onSelectionChanged: (selection) {
                  setState(() {
                    _selectedType = selection.first;
                    _selectedCategoryId = null;
                  });
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Số tiền (₫)',
                  prefixIcon: Icon(Icons.payments_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập số tiền';
                  }
                  final parsed = double.tryParse(
                    value.replaceAll(',', '').trim(),
                  );
                  if (parsed == null || parsed <= 0) {
                    return 'Số tiền phải lớn hơn 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              categoriesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Lỗi tải danh mục: $e'),
                data: (categories) {
                  final hasSelected = categories.any(
                    (c) => c.id == _selectedCategoryId,
                  );
                  final effectiveValue = hasSelected
                      ? _selectedCategoryId
                      : null;

                  return DropdownButtonFormField<String>(
                    initialValue: effectiveValue,
                    decoration: const InputDecoration(
                      labelText: 'Danh mục',
                      prefixIcon: Icon(Icons.category_outlined),
                    ),
                    items: categories
                        .map(
                          (c) => DropdownMenuItem<String>(
                            value: c.id,
                            child: Row(
                              children: [
                                Icon(
                                  FormatUtils.parseIcon(c.icon),
                                  size: 18,
                                  color: FormatUtils.parseColor(c.colorHex),
                                ),
                                const SizedBox(width: 8),
                                Text(c.name),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedCategoryId = value),
                    validator: (value) =>
                        value == null ? 'Vui lòng chọn danh mục' : null,
                  );
                },
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                ),
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Ngày giao dịch'),
                subtitle: Text(
                  FormatUtils.formatDate(_selectedDate.millisecondsSinceEpoch),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: _pickDate,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _noteController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Ghi chú (tùy chọn)',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSaving ? null : _submit,
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isEditing ? 'Lưu thay đổi' : 'Thêm giao dịch'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Bottom sheet dùng chung cho cả Thêm mới và Chỉnh sửa, tự lọc danh mục is_deleted = 0 đúng loại thu/chi
