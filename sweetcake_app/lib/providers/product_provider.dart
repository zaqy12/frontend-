import 'package:flutter/foundation.dart';

import '../models/product_model.dart';
import '../services/api_client.dart';
import '../services/product_service.dart';

/// Sumber data katalog produk: pencarian, filter kategori, pengurutan, paginasi.
class ProductProvider extends ChangeNotifier {
  ProductProvider(this._service);
  final ProductService _service;

  final List<ProductModel> _items = [];
  List<ProductModel> get items => List.unmodifiable(_items);

  bool _loading = false;
  bool _loadingMore = false;
  String? _error;
  int _page = 1;
  int _totalPages = 1;
  int _total = 0;

  String _search = '';
  int? _categoryId;
  String _sortBy = 'created_at';

  bool get loading => _loading;
  bool get loadingMore => _loadingMore;
  String? get error => _error;
  bool get hasMore => _page < _totalPages;
  int get total => _total;
  String get search => _search;
  int? get categoryId => _categoryId;
  String get sortBy => _sortBy;
  bool get isEmpty => !_loading && _error == null && _items.isEmpty;

  Future<void> load({bool refresh = false}) async {
    if (_loading) return;
    _loading = true;
    _error = null;
    _page = 1;
    if (refresh) _items.clear();
    notifyListeners();

    try {
      final result = await _service.fetch(
        search: _search,
        categoryId: _categoryId,
        sortBy: _sortBy,
        page: 1,
      );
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
        search: _search,
        categoryId: _categoryId,
        sortBy: _sortBy,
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

  void setSearch(String value) {
    if (_search == value) return;
    _search = value;
  }

  void setCategory(int? categoryId) {
    if (_categoryId == categoryId) return;
    _categoryId = categoryId;
  }

  void setSort(String sortBy) {
    if (_sortBy == sortBy) return;
    _sortBy = sortBy;
  }

  Future<void> resetFilters() async {
    _search = '';
    _categoryId = null;
    _sortBy = 'created_at';
    await load();
  }

  /// Dipakai setelah tambah/edit/hapus produk dari halaman admin.
  Future<void> refresh() => load();

  Future<ProductModel> createProduct({
    required int categoryId,
    required String name,
    String? description,
    required num price,
    required int stock,
    Uint8List? image,
    String? imageName,
  }) async {
    final product = await _service.create(
      categoryId: categoryId,
      name: name,
      description: description,
      price: price,
      stock: stock,
      image: image,
      imageName: imageName,
    );
    await load();
    return product;
  }

  Future<ProductModel> updateProduct(
    int id, {
    required int categoryId,
    required String name,
    String? description,
    required num price,
    required int stock,
    Uint8List? image,
    String? imageName,
  }) async {
    final product = await _service.update(
      id,
      categoryId: categoryId,
      name: name,
      description: description,
      price: price,
      stock: stock,
      image: image,
      imageName: imageName,
    );
    await load();
    return product;
  }

  Future<void> deleteProduct(int id) async {
    await _service.delete(id);
    _items.removeWhere((item) => item.id == id);
    _total = _total > 0 ? _total - 1 : 0;
    notifyListeners();
  }

  Future<ProductModel> deleteImage(int id) async {
    final updated = await _service.deleteImage(id);
    final index = _items.indexWhere((item) => item.id == id);
    if (index >= 0) _items[index] = updated;
    notifyListeners();
    return updated;
  }

  Future<ProductModel> fetchDetail(int id) => _service.fetchById(id);

  /// Daftar id produk yang baru saja diperbarui agar halaman detail ikut segar.
  void patch(ProductModel product) {
    final index = _items.indexWhere((item) => item.id == product.id);
    if (index >= 0) {
      _items[index] = product;
      notifyListeners();
    }
  }
}
