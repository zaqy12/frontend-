class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.name,
    this.description,
    this.productCount,
    this.createdAt,
  });

  final int id;
  final String name;
  final String? description;
  final int? productCount;
  final DateTime? createdAt;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: int.parse('${json['id']}'),
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      productCount:
          json['product_count'] == null ? null : int.parse('${json['product_count']}'),
      createdAt:
          json['created_at'] == null ? null : DateTime.tryParse('${json['created_at']}'),
    );
  }
}
