class ProductModel {
  const ProductModel({
    required this.id,
    required this.categoryId,
    required this.name,
    required this.price,
    required this.stock,
    this.description,
    this.imageUrl,
    this.categoryName,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final int categoryId;
  final String name;
  final String? description;
  final num price;
  final int stock;
  final String? imageUrl;
  final String? categoryName;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get inStock => stock > 0;
  bool get isLowStock => stock > 0 && stock <= 5;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    final category = json['category'];
    return ProductModel(
      id: int.parse('${json['id']}'),
      categoryId: int.parse('${json['category_id']}'),
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
      price: num.tryParse('${json['price']}') ?? 0,
      stock: int.tryParse('${json['stock']}') ?? 0,
      imageUrl: json['image_url'] as String?,
      categoryName: category is Map<String, dynamic>
          ? category['name'] as String?
          : json['category_name'] as String?,
      createdAt:
          json['created_at'] == null ? null : DateTime.tryParse('${json['created_at']}'),
      updatedAt:
          json['updated_at'] == null ? null : DateTime.tryParse('${json['updated_at']}'),
    );
  }
}
