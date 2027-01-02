import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/utils/app_date_utils.dart';
import '../../../core/utils/format_utils.dart';
import '../../categories/presentation/category_providers.dart';
import '../domain/budget_model.dart';
import 'budget_providers.dart';

Future<bool?> showBudgetFormSheet(
  BuildContext context, {
  BudgetModel? initialBudget,
}) {
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _BudgetFormSheet(initialBudget: initialBudget),
  );
}

class _BudgetFormSheet extends ConsumerStatefulWidget {
  const _BudgetFormSheet({this.initialBudget});

  final BudgetModel? initialBudget;

  @override
  ConsumerState<_BudgetFormSheet> createState() => _BudgetFormSheetState();
}

class _BudgetFormSheetState extends ConsumerState<_BudgetFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  String? _selectedCategoryId; // null = ngân sách tổng tháng
  bool _isSaving = false;

  bool get _isEditing => widget.initialBudget != null;

  @override
  void initState() {
    super.initState();
    _selectedCategoryId = widget.initialBudget?.categoryId;
    _amountController = TextEditingController(
      text: widget.initialBudget != null
          ? widget.initialBudget!.limitAmount.toStringAsFixed(0)
          : '',
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final raw = _amountController.text.replaceAll(',', '').trim();
      final amount = double.parse(raw);
      final userId = ref.read(currentUserIdProvider);
      final monthKey =
          widget.initialBudget?.month ??
          AppDateUtils.toMonthKey(ref.read(selectedMonthProvider));
      final repo = await ref.read(budgetRepositoryProvider.future);

      await repo.upsertBudget(
        userId: userId,
        monthKey: monthKey,
        categoryId: _selectedCategoryId,
        limitAmount: amount,
      );

      ref.invalidate(budgetProgressProvider);
      await checkBudgetAlerts(
        budgetRepo: repo,
        userId: userId,
        monthKey: monthKey,
        categoryId: _selectedCategoryId,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Không thể lưu ngân sách: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final expenseCategoriesAsync = ref.watch(
      activeCategoriesByTypeProvider('expense'),
    );
    final displayMonth = widget.initialBudget != null
        ? AppDateUtils.formatMonthKey(widget.initialBudget!.month)
        : AppDateUtils.toDisplayMonth(ref.watch(selectedMonthProvider));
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
                _isEditing
                    ? 'Sửa ngân sách ($displayMonth)'
                    : 'Đặt ngân sách ($displayMonth)',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              expenseCategoriesAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (e, _) => Text('Lỗi tải danh mục: $e'),
                data: (categories) {
                  final hasSelected =
                      _selectedCategoryId == null ||
                      categories.any((c) => c.id == _selectedCategoryId);
                  final showDeletedFallback = _isEditing && !hasSelected;
                  final effectiveValue = (hasSelected || showDeletedFallback)
                      ? _selectedCategoryId
                      : null;

                  return DropdownButtonFormField<String?>(
                    key: ValueKey(effectiveValue),
                    initialValue: effectiveValue,
                    decoration: const InputDecoration(
                      labelText: 'Phạm vi áp dụng',
                      prefixIcon: Icon(Icons.pie_chart_outline),
                    ),
                    items: [
                      const DropdownMenuItem<String?>(
                        value: null,
                        child: Text('Tổng chi tiêu cả tháng'),
                      ),
                      if (showDeletedFallback)
                        DropdownMenuItem<String?>(
                          value: _selectedCategoryId,
                          child: const Text('Danh mục đã xóa'),
                        ),
                      ...categories.map(
                        (c) => DropdownMenuItem<String?>(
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
                      ),
                    ],
                    onChanged: _isEditing
                        ? null
                        : (val) => setState(() => _selectedCategoryId = val),
                  );
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Hạn mức (₫)',
                  prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập hạn mức';
                  }
                  final parsed = double.tryParse(
                    value.replaceAll(',', '').trim(),
                  );
                  if (parsed == null || parsed <= 0) {
                    return 'Hạn mức phải lớn hơn 0';
                  }
                  return null;
                },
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
                    : Text(_isEditing ? 'Cập nhật hạn mức' : 'Lưu ngân sách'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
