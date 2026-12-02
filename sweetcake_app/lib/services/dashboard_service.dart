import '../models/dashboard_model.dart';
import 'api_client.dart';

class DashboardService {
  DashboardService(this._api);
  final ApiClient _api;

  Future<AdminDashboardModel> admin() async {
    final data = await _api.get('/dashboard/admin');
    return AdminDashboardModel.fromJson((data as Map).cast<String, dynamic>());
  }

  Future<UserDashboardModel> user() async {
    final data = await _api.get('/dashboard/user');
    return UserDashboardModel.fromJson((data as Map).cast<String, dynamic>());
  }
}
