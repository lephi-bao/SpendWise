import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../../../core/utils/format_utils.dart';
import '../domain/category_model.dart';
import 'category_providers.dart';

class CategoryFormSheet extends ConsumerStatefulWidget {
  const CategoryFormSheet({
    super.key,
    this.initialCategory,
    this.initialType = 'expense',
  });

  final CategoryModel? initialCategory;
  final String initialType;

  @override
  ConsumerState<CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends ConsumerState<CategoryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late String _type;
  late String _selectedIcon;
  late String _selectedColorHex;
  bool _isSaving = false;

  static const _iconOptions = <String, IconData>{
    'restaurant': Icons.restaurant,
    'shopping_bag': Icons.shopping_bag,
    'directions_car': Icons.directions_car,
    'home': Icons.home,
    'medical_services': Icons.medical_services,
    'school': Icons.school,
    'movie': Icons.movie,
    'bolt': Icons.bolt,
    'payments': Icons.payments,
    'savings': Icons.savings,
    'card_giftcard': Icons.card_giftcard,
    'trending_up': Icons.trending_up,
    'category': Icons.category,
  };

  static const _colorOptions = <String>[
    '#EF5350',
    '#EC407A',
    '#AB47BC',
    '#5C6BC0',
    '#42A5F5',
    '#26A69A',
    '#66BB6A',
    '#FFA726',
    '#8D6E63',
    '#78909C',
  ];

  bool get _isEditing => widget.initialCategory != null;

  @override
  void initState() {
    super.initState();
    final cat = widget.initialCategory;
    _nameController = TextEditingController(text: cat?.name ?? '');
    _type = cat?.type ?? widget.initialType;
    _selectedIcon = cat?.icon ?? 'category';
    _selectedColorHex = cat?.colorHex ?? _colorOptions.first;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);

    try {
      final repo = await ref.read(categoryRepositoryProvider.future);
      final userId = ref.read(currentUserIdProvider);

      if (_isEditing) {
        final updated = widget.initialCategory!.copyWith(
          name: _nameController.text.trim(),
          type: _type,
          icon: _selectedIcon,
          colorHex: _selectedColorHex,
        );
        await repo.updateCategory(updated);
      } else {
        await repo.createCategory(
          userId: userId,
          name: _nameController.text.trim(),
          type: _type,
          icon: _selectedIcon,
          colorHex: _selectedColorHex,
        );
      }

      ref.invalidate(activeCategoriesProvider);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Không thể lưu danh mục: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _isEditing ? 'Sửa danh mục' : 'Thêm danh mục',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'expense',
                    label: Text('Chi tiêu'),
                    icon: Icon(Icons.arrow_upward),
                  ),
                  ButtonSegment(
                    value: 'income',
                    label: Text('Thu nhập'),
                    icon: Icon(Icons.arrow_downward),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: _isEditing
                    ? null // Khóa đổi loại khi sửa để tránh lệch với giao dịch cũ
                    : (selection) => setState(() => _type = selection.first),
              ),
              if (_isEditing) ...[
                const SizedBox(height: 6),
                Text(
                  'Không thể đổi loại Thu/Chi khi sửa để giữ khớp với giao dịch cũ.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Tên danh mục',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Vui lòng nhập tên danh mục';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Text('Biểu tượng', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _iconOptions.entries.map((entry) {
                  final selected = entry.key == _selectedIcon;
                  final accent = FormatUtils.parseColor(_selectedColorHex);
                  return InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => setState(() => _selectedIcon = entry.key),
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: selected
                          ? accent
                          : Theme.of(context)
                                .colorScheme
                                .surfaceContainerHighest,
                      foregroundColor: selected
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                      child: Icon(entry.value, size: 20),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text('Màu sắc', style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _colorOptions.map((hex) {
                  final selected =
                      hex.toLowerCase() == _selectedColorHex.toLowerCase();
                  final color = FormatUtils.parseColor(hex);
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => setState(() => _selectedColorHex = hex),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: selected
                            ? Border.all(
                                color: Theme.of(context).colorScheme.onSurface,
                                width: 2.5,
                              )
                            : null,
                      ),
                      child: selected
                          ? const Icon(
                              Icons.check,
                              size: 18,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_isEditing ? 'Lưu thay đổi' : 'Tạo danh mục'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Bottom sheet dùng chung cho cả Thêm và Sửa danh mục (có validation tên không trống, chọn loại Thu/Chi, biểu tượng và màu sắc)
