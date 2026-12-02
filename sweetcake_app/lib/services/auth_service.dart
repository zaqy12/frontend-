import '../config/api_config.dart';
import '../models/user_model.dart';
import 'api_client.dart';

class AuthResult {
  const AuthResult({required this.user, required this.token});
  final UserModel user;
  final String token;
}

class AuthService {
  AuthService(this._api);
  final ApiClient _api;

  Future<AuthResult> login({required String email, required String password}) async {
    final data = await _api.post('/auth/login', body: {'email': email, 'password': password});
    return AuthResult(
      user: UserModel.fromJson((data['user'] as Map).cast<String, dynamic>()),
      token: data['token'] as String,
    );
  }

  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final data = await _api.post('/auth/register', body: {
      'name': name,
      'email': email,
      'password': password,
    });
    return AuthResult(
      user: UserModel.fromJson((data['user'] as Map).cast<String, dynamic>()),
      token: data['token'] as String,
    );
  }

  Future<UserModel> profile() async {
    final data = await _api.get('/auth/profile');
    return UserModel.fromJson((data as Map).cast<String, dynamic>());
  }

  /// Memastikan backend hidup (dipakai splash screen).
  Future<bool> healthCheck() async {
    try {
      await _api.get('/health');
      return true;
    } catch (_) {
      return false;
    }
  }

  String get baseUrl => ApiConfig.baseUrl;
}
