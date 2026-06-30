class ItemCategoryOption {
  const ItemCategoryOption({
    required this.id,
    required this.name,
    this.categoryCode,
    this.itemCount,
  });

  final int id;
  final String name;
  final String? categoryCode;
  final int? itemCount;

  factory ItemCategoryOption.fromJson(Map<String, dynamic> json) {
    return ItemCategoryOption(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['categoryName']?.toString() ?? '',
      categoryCode: json['categoryCode']?.toString(),
      itemCount: (json['itemCount'] as num?)?.toInt(),
    );
  }
}
