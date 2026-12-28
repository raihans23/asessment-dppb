import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../utils/app_navigator.dart';
import '../utils/json_helpers.dart';
import 'api_exception.dart';
import 'auth_service.dart';

/// Hasil pemanggilan API yang sudah dibuka envelope-nya.
class ApiResult {
  const ApiResult({required this.message, this.data, this.meta});

  final String message;
  final dynamic data;
  final Map<String, dynamic>? meta;

  /// `data` sebagai objek JSON.
  Map<String, dynamic> get dataMap =>
      data is Map<String, dynamic> ? data as Map<String, dynamic> : const {};

  /// `data` sebagai list objek JSON.
  List<Map<String, dynamic>> get dataList => data is List
      ? (data as List).whereType<Map<String, dynamic>>().toList()
      : const [];
}

/// Klien HTTP tunggal untuk semua endpoint terautentikasi.
///
/// Tanggung jawab:
/// - Menyisipkan header `Authorization: Bearer <token>`.
/// - Mengubah error jaringan/HTTP menjadi [ApiException] yang ramah.
/// - Saat menerima 401, mencoba refresh token lalu mengulang request sekali;
///   jika tetap gagal, menghapus sesi dan mengarahkan ke halaman login.
class ApiClient {
  ApiClient({
    http.Client? httpClient,
    AuthService? authService,
    this.onUnauthorized,
    String? baseUrl,
  }) : _http = httpClient ?? http.Client(),
       _auth = authService ?? AuthService.instance,
       baseUrl = baseUrl ?? AppConfig.baseUrl;

  /// Instance default yang dipakai seluruh service.
  static final ApiClient instance = ApiClient();

  final http.Client _http;
  final AuthService _auth;

  /// Base URL efektif (default dari [AppConfig.baseUrl]).
  final String baseUrl;

  /// Callback pengganti navigasi default saat sesi berakhir (untuk pengujian).
  final void Function()? onUnauthorized;

  Future<ApiResult> get(String path, {Map<String, String>? query}) {
    return _send('GET', path, query: query);
  }

  Future<ApiResult> post(String path, {Object? body}) {
    return _send('POST', path, body: body);
  }

  Future<ApiResult> put(
    String path, {
    Object? body,
    Map<String, String>? query,
  }) {
    return _send('PUT', path, body: body, query: query);
  }

  Future<ApiResult> delete(String path, {Map<String, String>? query}) {
    return _send('DELETE', path, query: query);
  }

  Future<ApiResult> _send(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool allowRetry = true,
  }) async {
    if (!AppConfig.isConfigured && baseUrl == AppConfig.baseUrl) {
      throw const ApiException(
        'Base URL API belum dikonfigurasi. Isi API_BASE_URL lewat '
        '--dart-define-from-file=env.json (lihat README).',
      );
    }

    final uri = Uri.parse(
      '$baseUrl$path',
    ).replace(queryParameters: query == null || query.isEmpty ? null : query);

    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';

    final token = _auth.token;

    if (token != null && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }

    http.Response response;

    try {
      final streamed = await _http
          .send(request)
          .timeout(AppConfig.requestTimeout);
      response = await http.Response.fromStream(streamed);
    } on TimeoutException {
      throw const ApiException(
        'Koneksi ke server terlalu lama. Periksa jaringan lalu coba lagi.',
      );
    } on SocketException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet kamu.',
      );
    } on http.ClientException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi internet kamu.',
      );
    }

    final result = _decodeBody(response.body);

    if (response.statusCode == 401 && allowRetry && !_isAuthEndpoint(path)) {
      final refreshed = await _auth.refreshSession();

      if (refreshed) {
        return _send(method, path, body: body, query: query, allowRetry: false);
      }

      _notifyUnauthorized();

      throw const ApiException(
        'Sesi kamu sudah berakhir. Silakan login kembali.',
        statusCode: 401,
        code: 'TOKEN_EXPIRED',
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (result['success'] == false) {
        throw ApiException(
          JsonHelpers.asString(result['message'], fallback: 'Permintaan gagal'),
          statusCode: response.statusCode,
          code: JsonHelpers.asNullableString(result['code']),
        );
      }

      return ApiResult(
        message: JsonHelpers.asString(result['message']),
        data: result['data'],
        meta: result['meta'] is Map<String, dynamic>
            ? result['meta'] as Map<String, dynamic>
            : null,
      );
    }

    throw ApiException(
      JsonHelpers.asString(
        result['message'],
        fallback: 'Permintaan gagal (kode ${response.statusCode})',
      ),
      statusCode: response.statusCode,
      code: JsonHelpers.asNullableString(result['code']),
    );
  }

  bool _isAuthEndpoint(String path) {
    return path.startsWith('/login') || path.startsWith('/refresh');
  }

  void _notifyUnauthorized() {
    final handler = onUnauthorized;

    if (handler != null) {
      handler();
      return;
    }

    AppNavigator.toLogin();
  }

  Map<String, dynamic> _decodeBody(String body) {
    try {
      final decoded = jsonDecode(body);

      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } on FormatException {
      // Bukan JSON (mis. halaman error hosting).
    }

    return <String, dynamic>{};
  }
}
