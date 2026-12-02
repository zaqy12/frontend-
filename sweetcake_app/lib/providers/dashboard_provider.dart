import 'package:flutter/foundation.dart';

import '../models/dashboard_model.dart';
import '../services/api_client.dart';
import '../services/dashboard_service.dart';

class DashboardProvider extends ChangeNotifier {
  DashboardProvider(this._service);
  final DashboardService _service;

  AdminDashboardModel? _admin;
  UserDashboardModel? _userModel;
  bool _loading = false;
  String? _error;

  AdminDashboardModel? get adminData => _admin;
  UserDashboardModel? get userData => _userModel;
  bool get loading => _loading;
  String? get error => _error;

  Future<void> loadAdmin() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _admin = await _service.admin();
    } on ApiException catch (err) {
      _error = err.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> loadUser() async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      _userModel = await _service.user();
    } on ApiException catch (err) {
      _error = err.message;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
