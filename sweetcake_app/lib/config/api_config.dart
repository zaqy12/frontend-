import 'package:flutter/foundation.dart';

/// Konfigurasi alamat REST API SweetCake.
///
/// Alamat otomatis menyesuaikan platform:
///   - Web / Windows / iOS simulator : http://localhost:5000/api
///   - Android emulator               : http://10.0.2.2:5000/api
///   - HP fisik                       : jalankan dengan
///       flutter run --dart-define=API_BASE_URL=http://192.168.1.10:5000/api
class ApiConfig {
  const ApiConfig._();

  static const String _override = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_override.isNotEmpty) return _override;
    if (kIsWeb) return 'http://localhost:5000/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:5000/api';
    }
    return 'http://localhost:5000/api';
  }

  /// Origin tanpa suffix /api — dipakai untuk menyusun URL gambar.
  static String get origin {
    final uri = Uri.parse(baseUrl);
    return '${uri.scheme}://${uri.authority}';
  }

  /// Mengubah "/uploads/xxx.jpg" menjadi URL lengkap yang bisa dimuat Image.network.
  static String? imageUrl(String? path) {
    if (path == null || path.isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return '$origin$path';
  }
}
