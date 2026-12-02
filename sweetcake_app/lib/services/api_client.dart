import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/api_config.dart';

/// Error dari backend atau jaringan, sudah siap ditampilkan ke pengguna.
class ApiException implements Exception {
  ApiException(this.message, {this.statusCode, this.errors = const []});

  final String message;
  final int? statusCode;
  final List<FieldError> errors;

  bool get isUnauthorized => statusCode == 401;
  bool get isForbidden => statusCode == 403;

  /// Pesan pertama per field, untuk ditampilkan di bawah input.
  String? fieldError(String field) {
    for (final error in errors) {
      if (error.field == field) return error.message;
    }
    return null;
  }

  @override
  String toString() => message;
}

class FieldError {
  const FieldError(this.field, this.message);
  final String field;
  final String message;
}

/// Pembungkus http mentah supaya mudah diganti saat pengujian.
typedef HttpRequest = Future<http.Response> Function();

/// Klien REST API SweetCake: menyisipkan token, menerjemahkan response,
/// dan menyatukan bentuk error.
class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  String? _token;

  /// Dipanggil ketika backend menjawab 401 (token kedaluwarsa).
  void Function()? onUnauthorized;

  void setToken(String? token) => _token = token;

  Map<String, String> get _headers {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (_token != null && _token!.isNotEmpty) {
      headers['Authorization'] = 'Bearer $_token';
    }
    return headers;
  }

  Uri _uri(String path, [Map<String, dynamic>? query]) {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path');
    if (query == null || query.isEmpty) return uri;
    final params = <String, String>{};
    query.forEach((key, value) {
      if (value != null && value.toString().isNotEmpty) {
        params[key] = value.toString();
      }
    });
    return uri.replace(queryParameters: {...uri.queryParameters, ...params});
  }

  Future<dynamic> get(String path, {Map<String, dynamic>? query}) =>
      _send(() => _client.get(_uri(path, query), headers: _headers));

  Future<dynamic> post(String path, {Object? body}) => _send(
        () => _client.post(
          _uri(path),
          headers: {..._headers, 'Content-Type': 'application/json'},
          body: jsonEncode(body ?? const {}),
        ),
      );

  Future<dynamic> put(String path, {Object? body}) => _send(
        () => _client.put(
          _uri(path),
          headers: {..._headers, 'Content-Type': 'application/json'},
          body: jsonEncode(body ?? const {}),
        ),
      );

  Future<dynamic> delete(String path) =>
      _send(() => _client.delete(_uri(path), headers: _headers));

  /// Kirim multipart (produk + gambar) dari bytes.
  ///
  /// Sengaja memakai bytes, bukan path file: di Flutter Web image_picker
  /// mengembalikan blob tanpa path nyata sehingga MultipartFile.fromPath
  /// tidak bisa dipakai.
  Future<dynamic> postMultipart(
    String path, {
    required Map<String, String> fields,
    Uint8List? fileBytes,
    String? fileName,
    String fileField = 'image',
  }) async {
    final request = http.MultipartRequest('POST', _uri(path))
      ..headers.addAll(_headers)
      ..fields.addAll(fields);
    if (fileBytes != null) {
      request.files.add(_multipartFile(fileField, fileBytes, fileName));
    }
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    return _decode(response);
  }

  Future<dynamic> putMultipart(
    String path, {
    required Map<String, String> fields,
    Uint8List? fileBytes,
    String? fileName,
    String fileField = 'image',
  }) async {
    final request = http.MultipartRequest('PUT', _uri(path))
      ..headers.addAll(_headers)
      ..fields.addAll(fields);
    if (fileBytes != null) {
      request.files.add(_multipartFile(fileField, fileBytes, fileName));
    }
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    return _decode(response);
  }

  /// Backend memvalidasi MIME type DAN ekstensi, jadi keduanya harus ikut
  /// dikirim. Nama default dipakai bila picker tidak memberi nama file.
  http.MultipartFile _multipartFile(String field, Uint8List bytes, String? name) {
    final filename = (name == null || name.isEmpty) ? 'upload.jpg' : name;
    return http.MultipartFile.fromBytes(
      field,
      bytes,
      filename: filename,
      contentType: _mediaTypeOf(filename),
    );
  }

  MediaType _mediaTypeOf(String filename) {
    switch (filename.toLowerCase().split('.').last) {
      case 'png':
        return MediaType('image', 'png');
      case 'webp':
        return MediaType('image', 'webp');
      default:
        return MediaType('image', 'jpeg');
    }
  }

  Future<dynamic> _send(HttpRequest request) async {
    try {
      final response = await request();
      return _decode(response);
    } on SocketException {
      throw ApiException(
        'Tidak dapat terhubung ke server. Pastikan backend berjalan di ${ApiConfig.baseUrl}.',
      );
    } on http.ClientException {
      throw ApiException(
        'Koneksi ke server gagal. Periksa jaringan dan alamat API (${ApiConfig.baseUrl}).',
      );
    }
  }

  dynamic _decode(http.Response response) {
    final body = response.body.isEmpty ? null : jsonDecode(response.body);
    final isJson = body is Map<String, dynamic>;

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (!isJson) return body;
      return body['data'];
    }

    if (response.statusCode == 401 && onUnauthorized != null) {
      onUnauthorized!();
    }

    if (isJson) {
      final rawErrors = body['errors'];
      final errors = <FieldError>[];
      if (rawErrors is List) {
        for (final item in rawErrors) {
          if (item is Map) {
            errors.add(FieldError('${item['field']}', '${item['message']}'));
          }
        }
      }
      throw ApiException(
        body['message'] as String? ?? 'Permintaan gagal (${response.statusCode})',
        statusCode: response.statusCode,
        errors: errors,
      );
    }

    throw ApiException(
      'Permintaan gagal (${response.statusCode})',
      statusCode: response.statusCode,
    );
  }

  /// Meta paginasi dari response terakhir tidak disimpan di sini;
  /// service yang membutuhkannya memakai [getWithMeta].
  Future<ApiResult> getWithMeta(String path, {Map<String, dynamic>? query}) async {
    final uri = _uri(path, query);
    final response = await _client.get(uri, headers: _headers);
    final body = jsonDecode(response.body);
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return ApiResult(
        data: body['data'],
        meta: (body['meta'] as Map?)?.cast<String, dynamic>(),
      );
    }
    _decode(response);
    return const ApiResult(data: null);
  }
}

class ApiResult {
  const ApiResult({required this.data, this.meta});
  final dynamic data;
  final Map<String, dynamic>? meta;
}
