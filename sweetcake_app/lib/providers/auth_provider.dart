import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_model.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';

/// Menyimpan sesi login (token JWT + data user) di shared_preferences.
class AuthProvider extends ChangeNotifier {
  AuthProvider(this._authService, this._api) {
    _api.onUnauthorized = _handleUnauthorized;
  }

  static const String _tokenKey = 'sweetcake_token';
  static const String _userKey = 'sweetcake_user';

  final AuthService _authService;
  final ApiClient _api;

  UserModel? _user;
  String? _token;
  bool _loading = false;
  bool _restoring = true;
  String? _error;

  UserModel? get user => _user;
  String? get token => _token;
  bool get loading => _loading;
  bool get restoring => _restoring;
  String? get error => _error;
  bool get isLoggedIn => _token != null && _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;

  /// Dipanggil sekali saat aplikasi dibuka.
  Future<void> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(_tokenKey);
      final rawUser = prefs.getString(_userKey);

      if (token == null || token.isEmpty || rawUser == null) {
        _restoring = false;
        notifyListeners();
        return;
      }

      // Tampilkan data tersimpan lebih dulu agar splash tidak terasa lambat.
      _token = token;
      _user = UserModel.fromJson(jsonDecode(rawUser) as Map<String, dynamic>);
      _api.setToken(token);

      // Verifikasi token ke backend: bila 401, sesi dibersihkan.
      try {
        final fresh = await _authService.profile();
        _user = fresh;
        await _persist();
      } on ApiException catch (err) {
        if (err.isUnauthorized) {
          await _clearSession();
        }
        // Error jaringan: tetap pakai sesi tersimpan agar aplikasi bisa dibuka.
      }
    } catch (err) {
      debugPrint('Gagal memulihkan sesi: $err');
      await _clearSession();
    } finally {
      _restoring = false;
      notifyListeners();
    }
  }

  Future<bool> login({required String email, required String password}) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _authService.login(email: email.trim(), password: password);
      await _applyAuth(result);
      return true;
    } on ApiException catch (err) {
      _error = err.message;
      rethrow;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
  }) async {
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final result = await _authService.register(
        name: name.trim(),
        email: email.trim(),
        password: password,
      );
      await _applyAuth(result);
      return true;
    } on ApiException catch (err) {
      _error = err.message;
      rethrow;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    await _clearSession();
    notifyListeners();
  }

  Future<void> _applyAuth(AuthResult result) async {
    _token = result.token;
    _user = result.user;
    _api.setToken(result.token);
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    if (_token != null) await prefs.setString(_tokenKey, _token!);
    if (_user != null) await prefs.setString(_userKey, jsonEncode(_user!.toJson()));
  }

  Future<void> _clearSession() async {
    _token = null;
    _user = null;
    _api.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
  }

  /// Backend menjawab 401: sesi tidak berlaku lagi.
  void _handleUnauthorized() {
    if (_token == null) return;
    _token = null;
    _user = null;
    _api.setToken(null);
    _error = 'Sesi login berakhir, silakan login kembali';
    notifyListeners();
    SharedPreferences.getInstance().then((prefs) {
      prefs.remove(_tokenKey);
      prefs.remove(_userKey);
    });
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    notifyListeners();
  }
}
