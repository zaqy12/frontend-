class OrderItemModel {
  const OrderItemModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.price,
    required this.subtotal,
    this.imageUrl,
  });

  final int id;
  final int productId;
  final String productName;
  final int quantity;
  final num price;
  final num subtotal;
  final String? imageUrl;

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: int.parse('${json['id']}'),
      productId: int.parse('${json['product_id']}'),
      productName: json['product_name'] as String? ?? 'Produk',
      quantity: int.tryParse('${json['quantity']}') ?? 0,
      price: num.tryParse('${json['price']}') ?? 0,
      subtotal: num.tryParse('${json['subtotal']}') ?? 0,
      imageUrl: json['image_url'] as String?,
    );
  }
}

class OrderModel {
  const OrderModel({
    required this.id,
    required this.userId,
    required this.totalPrice,
    required this.status,
    this.customerName,
    this.customerEmail,
    this.notes,
    this.itemCount,
    this.createdAt,
    this.items = const [],
  });

  final int id;
  final int userId;
  final num totalPrice;
  final String status;
  final String? customerName;
  final String? customerEmail;
  final String? notes;
  final int? itemCount;
  final DateTime? createdAt;
  final List<OrderItemModel> items;

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return OrderModel(
      id: int.parse('${json['id']}'),
      userId: int.parse('${json['user_id']}'),
      totalPrice: num.tryParse('${json['total_price']}') ?? 0,
      status: json['status'] as String? ?? 'pending',
      customerName: json['customer_name'] as String?,
      customerEmail: json['customer_email'] as String?,
      notes: json['notes'] as String?,
      itemCount: json['item_count'] == null ? null : int.parse('${json['item_count']}'),
      createdAt:
          json['created_at'] == null ? null : DateTime.tryParse('${json['created_at']}'),
      items: rawItems is List
          ? rawItems
              .whereType<Map<String, dynamic>>()
              .map(OrderItemModel.fromJson)
              .toList()
          : const [],
    );
  }
}
