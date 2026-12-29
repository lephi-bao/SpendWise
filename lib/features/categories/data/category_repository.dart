import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/database_helper.dart';
import '../../../core/database/default_categories.dart';
import '../../../core/utils/app_date_utils.dart';
import '../domain/category_model.dart';

class CategoryRepository {
  CategoryRepository(this._db);

  final Database _db;
  static const _uuid = Uuid();

  /// Chỉ lấy danh mục còn hoạt động (is_deleted = 0) để hiển thị dropdown chọn danh mục.
  Future<List<CategoryModel>> getActiveCategories(
    String userId, {
    String? type,
  }) async {
    final where = StringBuffer('user_id = ? AND is_deleted = 0');
    final args = <Object>[userId];

    if (type != null) {
      where.write(' AND type = ?');
      args.add(type);
    }

    final rows = await _db.query(
      'categories',
      where: where.toString(),
      whereArgs: args,
      orderBy: 'is_default DESC, name ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<CategoryModel?> getById(String userId, String id) async {
    final rows = await _db.query(
      'categories',
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CategoryModel.fromMap(rows.first);
  }

  /// Khởi tạo bộ danh mục mẫu nếu tài khoản chưa có bất kỳ danh mục nào.
  Future<void> seedDefaultsIfEmpty(String userId) async {
    final hasAny = await DatabaseHelper.instance.hasAnyCategory(_db, userId);
    if (hasAny) return;

    final now = AppDateUtils.nowMs();
    final batch = _db.batch();
    for (final seed in DefaultCategories.items) {
      batch.insert('categories', {
        'user_id': userId,
        'id': seed.id,
        'name': seed.name,
        'type': seed.type,
        'icon': seed.icon,
        'color_hex': seed.colorHex,
        'is_default': 1,
        'updated_at': now,
        'is_deleted': 0,
        'is_synced': 0,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<CategoryModel> createCategory({
    required String userId,
    required String name,
    required String type,
    required String icon,
    required String colorHex,
  }) async {
    final category = CategoryModel(
      userId: userId,
      id: _uuid.v4(),
      name: name.trim(),
      type: type,
      icon: icon,
      colorHex: colorHex,
      isDefault: false,
      updatedAt: AppDateUtils.nowMs(),
      isDeleted: false,
      isSynced: false,
    );
    await _db.insert('categories', category.toMap());
    return category;
  }

  Future<void> updateCategory(CategoryModel category) async {
    final updated = category.copyWith(
      updatedAt: AppDateUtils.nowMs(),
      isSynced: false,
    );
    await _db.update(
      'categories',
      updated.toMap(),
      where: 'user_id = ? AND id = ?',
      whereArgs: [category.userId, category.id],
    );
  }

  /// Xóa mềm: giữ nguyên bản ghi để các giao dịch cũ vẫn JOIN ra tên danh mục.
  Future<void> softDeleteCategory(String userId, String id) async {
    await _db.update(
      'categories',
      {'is_deleted': 1, 'updated_at': AppDateUtils.nowMs(), 'is_synced': 0},
      where: 'user_id = ? AND id = ?',
      whereArgs: [userId, id],
    );
  }
}
