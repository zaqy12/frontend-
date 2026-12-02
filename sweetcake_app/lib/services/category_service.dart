import '../models/category_model.dart';
import 'api_client.dart';

class CategoryService {
  CategoryService(this._api);
  final ApiClient _api;

  Future<List<CategoryModel>> fetchAll() async {
    final data = await _api.get('/categories');
    return (data as List)
        .whereType<Map>()
        .map((e) => CategoryModel.fromJson(e.cast<String, dynamic>()))
        .toList();
  }

  Future<CategoryModel> create({required String name, String? description}) async {
    final data = await _api.post('/categories', body: {
      'name': name,
      if (description != null && description.trim().isNotEmpty) 'description': description.trim(),
    });
    return CategoryModel.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<CategoryModel> update(
    int id, {
    required String name,
    String? description,
  }) async {
    final data = await _api.put('/categories/$id', body: {
      'name': name,
      'description': description?.trim() ?? '',
    });
    return CategoryModel.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<void> delete(int id) => _api.delete('/categories/$id');
}
