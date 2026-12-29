class CategoryModel {
  const CategoryModel({
    required this.userId,
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.colorHex,
    this.isDefault = false,
    required this.updatedAt,
    this.isDeleted = false,
    this.isSynced = false,
  });

  final String userId;
  final String id;
  final String name;
  final String type; // 'income' | 'expense'
  final String icon;
  final String colorHex;
  final bool isDefault;
  final int updatedAt;
  final bool isDeleted;
  final bool isSynced;

  factory CategoryModel.fromMap(Map<String, dynamic> map) {
    return CategoryModel(
      userId: map['user_id'] as String,
      id: map['id'] as String,
      name: map['name'] as String,
      type: map['type'] as String,
      icon: map['icon'] as String,
      colorHex: map['color_hex'] as String,
      isDefault: (map['is_default'] as int? ?? 0) == 1,
      updatedAt: map['updated_at'] as int,
      isDeleted: (map['is_deleted'] as int? ?? 0) == 1,
      isSynced: (map['is_synced'] as int? ?? 0) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'id': id,
      'name': name,
      'type': type,
      'icon': icon,
      'color_hex': colorHex,
      'is_default': isDefault ? 1 : 0,
      'updated_at': updatedAt,
      'is_deleted': isDeleted ? 1 : 0,
      'is_synced': isSynced ? 1 : 0,
    };
  }

  CategoryModel copyWith({
    String? name,
    String? type,
    String? icon,
    String? colorHex,
    int? updatedAt,
    bool? isDeleted,
    bool? isSynced,
  }) {
    return CategoryModel(
      userId: userId,
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      icon: icon ?? this.icon,
      colorHex: colorHex ?? this.colorHex,
      isDefault: isDefault,
      updatedAt: updatedAt ?? this.updatedAt,
      isDeleted: isDeleted ?? this.isDeleted,
      isSynced: isSynced ?? this.isSynced,
    );
  }
}
