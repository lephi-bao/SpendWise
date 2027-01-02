class DefaultCategorySeed {
  const DefaultCategorySeed({
    required this.id,
    required this.name,
    required this.type,
    required this.icon,
    required this.colorHex,
  });

  final String id;
  final String name;
  final String type; // 'income' | 'expense'
  final String icon;
  final String colorHex;
}

class DefaultCategories {
  DefaultCategories._();

  static const List<DefaultCategorySeed> items = [
    // Chi tiêu
    DefaultCategorySeed(
      id: 'default_an_uong',
      name: 'Ăn uống',
      type: 'expense',
      icon: 'restaurant',
      colorHex: '#EF785B',
    ),
    DefaultCategorySeed(
      id: 'default_di_chuyen',
      name: 'Di chuyển',
      type: 'expense',
      icon: 'directions_car',
      colorHex: '#4D8EDB',
    ),
    DefaultCategorySeed(
      id: 'default_mua_sam',
      name: 'Mua sắm',
      type: 'expense',
      icon: 'shopping_bag',
      colorHex: '#7C62D5',
    ),
    DefaultCategorySeed(
      id: 'default_hoa_don',
      name: 'Hóa đơn',
      type: 'expense',
      icon: 'receipt_long',
      colorHex: '#D49B19',
    ),
    DefaultCategorySeed(
      id: 'default_giai_tri',
      name: 'Giải trí',
      type: 'expense',
      icon: 'movie',
      colorHex: '#29999C',
    ),
    // Thu nhập
    DefaultCategorySeed(
      id: 'default_luong',
      name: 'Lương',
      type: 'income',
      icon: 'payments',
      colorHex: '#168B66',
    ),
    DefaultCategorySeed(
      id: 'default_thuong',
      name: 'Thưởng / Làm thêm',
      type: 'income',
      icon: 'savings',
      colorHex: '#18A677',
    ),
    DefaultCategorySeed(
      id: 'default_thu_khac',
      name: 'Thu nhập khác',
      type: 'income',
      icon: 'attach_money',
      colorHex: '#4D8EDB',
    ),
  ];
}
