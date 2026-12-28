import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';
import '../models/auth_session.dart';
import '../models/user.dart';
import '../utils/json_helpers.dart';
import 'api_exception.dart';

/// Layanan autentikasi: login, simpan token, refresh token, logout.
///
/// Token disimpan di perangkat memakai `shared_preferences` sehingga
/// pengguna bisa auto-login saat aplikasi dibuka kembali.
class AuthService {
  AuthService({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  /// Instance default yang dipakai seluruh aplikasi.
  static final AuthService instance = AuthService();

  static const String _tokenKey = 'auth_token';
  static const String _refreshTokenKey = 'auth_refresh_token';
  static const String _expiresAtKey = 'auth_expires_at';
  static const String _userKey = 'auth_user';

  final http.Client _http;

  AuthSession? _session;

  AuthSession? get session => _session;

  bool get isLoggedIn => _session != null;

  String? get token => _session?.token;

  /// Muat sesi dari penyimpanan (auto-login).
  ///
  /// Jika access token sudah kedaluwarsa tetapi refresh token masih ada,
  /// sesi diperbarui otomatis lewat endpoint refresh.
  Future<AuthSession?> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();

    final token = prefs.getString(_tokenKey) ?? '';
    final refreshToken = prefs.getString(_refreshTokenKey) ?? '';

    if (token.isEmpty) {
      return null;
    }

    _session = AuthSession(
      token: token,
      refreshToken: refreshToken,
      expiresAt:
          DateTime.tryParse(prefs.getString(_expiresAtKey) ?? '') ??
          DateTime.now(),
      user: _decodeUser(prefs.getString(_userKey)),
    );

    if (_session!.isExpired) {
      if (refreshToken.isEmpty) {
        await clearSession();
        return null;
      }

      final refreshed = await refreshSession();

      if (!refreshed) {
        return null;
      }
    }

    return _session;
  }

  /// Login ke `POST /login.php` lalu simpan token ke perangkat.
  Future<AuthSession> login({
    required String username,
    required String password,
  }) async {
    final result = await _send(
      'POST',
      '/login.php',
      body: {'username': username, 'password': password},
    );

    final data = result['data'];

    if (result['success'] != true || data is! Map<String, dynamic>) {
      throw ApiException(
        JsonHelpers.asString(result['message'], fallback: 'Login gagal'),
      );
    }

    final session = AuthSession.fromJson(data);
    await _saveSession(session);

    return session;
  }

  /// Perbarui access token memakai refresh token.
  ///
  /// Mengembalikan `true` jika berhasil. Jika gagal, sesi dihapus.
  Future<bool> refreshSession() async {
    var refreshToken = _session?.refreshToken ?? '';

    if (refreshToken.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      refreshToken = prefs.getString(_refreshTokenKey) ?? '';
    }

    if (refreshToken.isEmpty) {
      await clearSession();
      return false;
    }

    try {
      final result = await _send(
        'POST',
        '/refresh.php',
        body: {'refresh_token': refreshToken},
      );

      final data = result['data'];

      if (result['success'] != true || data is! Map<String, dynamic>) {
        await clearSession();
        return false;
      }

      await _saveSession(AuthSession.fromJson(data));

      return true;
    } on ApiException {
      await clearSession();
      return false;
    }
  }

  /// Logout: cabut token di server (best effort) lalu hapus dari perangkat.
  Future<void> logout() async {
    try {
      await _send(
        'POST',
        '/logout.php',
        body: {'refresh_token': _session?.refreshToken ?? ''},
        token: _session?.token,
      );
    } on ApiException {
      // Token mungkin sudah tidak berlaku; tetap lanjut hapus sesi lokal.
    }

    await clearSession();
  }

  /// Hapus token dari perangkat.
  Future<void> clearSession() async {
    _session = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_refreshTokenKey);
    await prefs.remove(_expiresAtKey);
    await prefs.remove(_userKey);
  }

  Future<void> _saveSession(AuthSession session) async {
    _session = session;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, session.token);
    await prefs.setString(_refreshTokenKey, session.refreshToken);
    await prefs.setString(_expiresAtKey, session.expiresAt.toIso8601String());
    await prefs.setString(_userKey, jsonEncode(session.user.toJson()));
  }

  User _decodeUser(String? raw) {
    if (raw == null || raw.isEmpty) {
      return const User(id: 0, name: '', username: '');
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is Map<String, dynamic>) {
        return User.fromJson(decoded);
      }
    } on FormatException {
      // Data rusak: abaikan, pakai user kosong.
    }

    return const User(id: 0, name: '', username: '');
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    String? token,
  }) async {
    final uri = Uri.parse('${AppConfig.baseUrl}$path');

    final request = http.Request(method, uri)
      ..headers['Accept'] = 'application/json';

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

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return result;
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
