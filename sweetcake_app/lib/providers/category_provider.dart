import 'package:flutter/foundation.dart';

import '../models/category_model.dart';
import '../services/api_client.dart';
import '../services/category_service.dart';

class CategoryProvider extends ChangeNotifier {
  CategoryProvider(this._service);
  final CategoryService _service;

  List<CategoryModel> _items = [];
  bool _loading = false;
  String? _error;

  List<CategoryModel> get items => List.unmodifiable(_items);
  bool get loading => _loading;
  String? get error => _error;

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      _loading = true;
      _error = null;
      notifyListeners();
    }
    try {
      _items = await _service.fetchAll();
      _error = null;
    } on ApiException catch (err) {
      _error = err.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  CategoryModel? byId(int? id) {
    if (id == null) return null;
    for (final category in _items) {
      if (category.id == id) return category;
    }
    return null;
  }

  Future<CategoryModel> create({required String name, String? description}) async {
    final category = await _service.create(name: name, description: description);
    await load(silent: true);
    return category;
  }

  Future<CategoryModel> update(
    int id, {
    required String name,
    String? description,
  }) async {
    final category = await _service.update(id, name: name, description: description);
    await load(silent: true);
    return category;
  }

  Future<void> delete(int id) async {
    await _service.delete(id);
    _items.removeWhere((item) => item.id == id);
    notifyListeners();
  }
}
