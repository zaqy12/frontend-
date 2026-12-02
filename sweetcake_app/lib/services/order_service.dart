import '../models/order_model.dart';
import 'api_client.dart';

class OrderPage {
  const OrderPage({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.total,
  });

  final List<OrderModel> items;
  final int page;
  final int totalPages;
  final int total;

  bool get hasMore => page < totalPages;
}

class OrderService {
  OrderService(this._api);
  final ApiClient _api;

  Future<OrderPage> fetch({
    String? status,
    String? search,
    int page = 1,
    int limit = 10,
  }) async {
    final result = await _api.getWithMeta('/orders', query: {
      'status': status,
      'search': search,
      'page': page,
      'limit': limit,
    });

    final items = ((result.data as List?) ?? const [])
        .whereType<Map>()
        .map((e) => OrderModel.fromJson(e.cast<String, dynamic>()))
        .toList();

    final meta = result.meta ?? const {};
    return OrderPage(
      items: items,
      page: int.tryParse('${meta['page'] ?? page}') ?? page,
      totalPages: int.tryParse('${meta['total_pages'] ?? 1}') ?? 1,
      total: int.tryParse('${meta['total'] ?? items.length}') ?? items.length,
    );
  }

  Future<OrderModel> fetchById(int id) async {
    final data = await _api.get('/orders/$id');
    return OrderModel.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<OrderModel> create({
    required List<({int productId, int quantity})> items,
    String? notes,
  }) async {
    final data = await _api.post('/orders', body: {
      'items': items
          .map((item) => {'product_id': item.productId, 'quantity': item.quantity})
          .toList(),
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
    });
    return OrderModel.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<OrderModel> updateStatus(int id, String status) async {
    final data = await _api.put('/orders/$id/status', body: {'status': status});
    return OrderModel.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<void> delete(int id) => _api.delete('/orders/$id');
}
