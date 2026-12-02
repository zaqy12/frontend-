import 'package:flutter/foundation.dart';

import '../models/order_model.dart';
import '../services/api_client.dart';
import '../services/order_service.dart';

/// Item keranjang di sisi Flutter (hanya menyimpan id, jumlah, dan snapshot produk).
class CartItem {
  CartItem({
    required this.productId,
    required this.name,
    required this.price,
    required this.stock,
    required this.quantity,
    this.imageUrl,
  });

  final int productId;
  final String name;
  final num price;
  final int stock;
  final int quantity;
  final String? imageUrl;

  num get subtotal => price * quantity;

  CartItem copyWith({int? quantity}) => CartItem(
        productId: productId,
        name: name,
        price: price,
        stock: stock,
        quantity: quantity ?? this.quantity,
        imageUrl: imageUrl,
      );
}

class CartProvider extends ChangeNotifier {
  final Map<int, CartItem> _items = {};

  List<CartItem> get items => _items.values.toList(growable: false);
  bool get isEmpty => _items.isEmpty;
  int get count => _items.values.fold(0, (sum, item) => sum + item.quantity);
  num get total => _items.values.fold<num>(0, (sum, item) => sum + item.subtotal);

  int quantityOf(int productId) => _items[productId]?.quantity ?? 0;

  void add({
    required int productId,
    required String name,
    required num price,
    required int stock,
    int quantity = 1,
    String? imageUrl,
  }) {
    final existing = _items[productId];
    final nextQuantity = (existing?.quantity ?? 0) + quantity;
    if (nextQuantity > stock) return;
    _items[productId] = CartItem(
      productId: productId,
      name: name,
      price: price,
      stock: stock,
      quantity: nextQuantity,
      imageUrl: imageUrl,
    );
    notifyListeners();
  }

  void setQuantity(int productId, int quantity) {
    final item = _items[productId];
    if (item == null) return;
    if (quantity <= 0) {
      _items.remove(productId);
    } else if (quantity <= item.stock) {
      _items[productId] = item.copyWith(quantity: quantity);
    }
    notifyListeners();
  }

  void remove(int productId) {
    _items.remove(productId);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    notifyListeners();
  }
}

class OrderProvider extends ChangeNotifier {
  OrderProvider(this._service);
  final OrderService _service;

  final List<OrderModel> _items = [];
  List<OrderModel> get items => List.unmodifiable(_items);

  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  String? _statusFilter;
  String _search = '';
  int _page = 1;
  int _totalPages = 1;
  int _total = 0;

  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  String? get error => _error;
  String? get statusFilter => _statusFilter;
  String get search => _search;
  int get total => _total;
  bool get hasMore => _page < _totalPages;
  bool get isEmpty => !_loading && _error == null && _items.isEmpty;

  Future<void> load({bool refresh = false}) async {
    if (_loading) return;
    _loading = true;
    _error = null;
    _page = 1;
    if (refresh) _items.clear();
    notifyListeners();
    try {
      final result = await _service.fetch(status: _statusFilter, search: _search, page: 1);
      _items
        ..clear()
        ..addAll(result.items);
      _page = result.page;
      _totalPages = result.totalPages;
      _total = result.total;
    } on ApiException catch (err) {
      _error = err.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadMore() async {
    if (_loading || _loadingMore || !hasMore) return;
    _loadingMore = true;
    notifyListeners();
    try {
      final result = await _service.fetch(
        status: _statusFilter,
        search: _search,
        page: _page + 1,
      );
      _items.addAll(result.items);
      _page = result.page;
      _totalPages = result.totalPages;
      _total = result.total;
    } on ApiException catch (err) {
      _error = err.message;
    } finally {
      _loadingMore = false;
      notifyListeners();
    }
  }

  void setStatusFilter(String? status) {
    _statusFilter = status;
  }

  void setSearch(String value) => _search = value;

  Future<OrderModel> createOrder({
    required List<({int productId, int quantity})> items,
    String? notes,
  }) async {
    final order = await _service.create(items: items, notes: notes);
    await load(refresh: true);
    return order;
  }

  Future<OrderModel> updateStatus(int id, String status) async {
    final order = await _service.updateStatus(id, status);
    final index = _items.indexWhere((item) => item.id == id);
    if (index >= 0) {
      _items[index] = order;
      notifyListeners();
    }
    return order;
  }

  Future<void> deleteOrder(int id) async {
    await _service.delete(id);
    _items.removeWhere((item) => item.id == id);
    _total = _total > 0 ? _total - 1 : 0;
    notifyListeners();
  }

  Future<OrderModel> fetchDetail(int id) => _service.fetchById(id);
}
