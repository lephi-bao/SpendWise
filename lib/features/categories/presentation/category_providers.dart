import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_providers.dart';
import '../data/category_repository.dart';
import '../domain/category_model.dart';

final categoryRepositoryProvider = FutureProvider<CategoryRepository>((
  ref,
) async {
  final db = await ref.watch(databaseProvider.future);
  return CategoryRepository(db);
});

/// Danh sách toàn bộ danh mục đang hoạt động (tự seed nếu user local chưa có).
final activeCategoriesProvider = FutureProvider<List<CategoryModel>>((
  ref,
) async {
  final userId = ref.watch(currentUserIdProvider);
  final repo = await ref.watch(categoryRepositoryProvider.future);
  await repo.seedDefaultsIfEmpty(userId);
  return repo.getActiveCategories(userId);
});

/// Lọc nhanh danh mục đang hoạt động theo loại ('income' hoặc 'expense').
final activeCategoriesByTypeProvider =
    FutureProvider.family<List<CategoryModel>, String>((ref, type) async {
      final all = await ref.watch(activeCategoriesProvider.future);
      return all.where((c) => c.type == type).toList();
    });
