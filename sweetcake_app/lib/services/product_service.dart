import 'dart:typed_data';

import '../models/product_model.dart';
import 'api_client.dart';

class ProductPage {
  const ProductPage({
    required this.items,
    required this.page,
    required this.totalPages,
    required this.total,
  });

  final List<ProductModel> items;
  final int page;
  final int totalPages;
  final int total;

  bool get hasMore => page < totalPages;
}

class ProductService {
  ProductService(this._api);
  final ApiClient _api;

  Future<ProductPage> fetch({
    String? search,
    int? categoryId,
    String sortBy = 'created_at',
    String order = 'desc',
    int page = 1,
    int limit = 12,
  }) async {
    final result = await _api.getWithMeta('/products', query: {
      'search': search,
      'category_id': categoryId,
      'sort_by': sortBy,
      'order': order,
      'page': page,
      'limit': limit,
    });

    final items = ((result.data as List?) ?? const [])
        .whereType<Map>()
        .map((e) => ProductModel.fromJson(e.cast<String, dynamic>()))
        .toList();

    final meta = result.meta ?? const {};
    return ProductPage(
      items: items,
      page: int.tryParse('${meta['page'] ?? page}') ?? page,
      totalPages: int.tryParse('${meta['total_pages'] ?? 1}') ?? 1,
      total: int.tryParse('${meta['total'] ?? items.length}') ?? items.length,
    );
  }

  Future<ProductModel> fetchById(int id) async {
    final data = await _api.get('/products/$id');
    return ProductModel.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<ProductModel> create({
    required int categoryId,
    required String name,
    String? description,
    required num price,
    required int stock,
    Uint8List? image,
    String? imageName,
  }) async {
    final data = await _api.postMultipart(
      '/products',
      fields: {
        'category_id': '$categoryId',
        'name': name,
        'description': description ?? '',
        'price': '$price',
        'stock': '$stock',
      },
      fileBytes: image,
      fileName: imageName,
    );
    return ProductModel.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<ProductModel> update(
    int id, {
    required int categoryId,
    required String name,
    String? description,
    required num price,
    required int stock,
    Uint8List? image,
    String? imageName,
  }) async {
    final data = await _api.putMultipart(
      '/products/$id',
      fields: {
        'category_id': '$categoryId',
        'name': name,
        'description': description ?? '',
        'price': '$price',
        'stock': '$stock',
      },
      fileBytes: image,
      fileName: imageName,
    );
    return ProductModel.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<void> delete(int id) => _api.delete('/products/$id');

  Future<ProductModel> deleteImage(int id) async {
    final data = await _api.delete('/products/$id/image');
    return ProductModel.fromJson((data as Map).cast<String, dynamic>());
  }
}
