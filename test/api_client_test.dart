import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asessment2/services/api_client.dart';
import 'package:asessment2/services/api_exception.dart';
import 'package:asessment2/services/auth_service.dart';

const String _baseUrl = 'https://test.local/api';

Map<String, dynamic> _envelope({
  bool success = true,
  String message = 'OK',
  Object? data,
  Map<String, dynamic>? meta,
  String? code,
}) {
  return {
    'success': success,
    'message': message,
    'data': data,
    'meta': ?meta,
    'code': ?code,
  };
}

Future<AuthService> _authWithSession({
  http.Client? client,
  String token = '***',
  String refreshToken = '***',
  DateTime? expiresAt,
}) async {
  SharedPreferences.setMockInitialValues({
    'auth_token': token,
    'auth_refresh_token': refreshToken,
    'auth_expires_at':
        (expiresAt ?? DateTime.now().add(const Duration(hours: 1)))
            .toIso8601String(),
    'auth_user': jsonEncode({
      'id': 3,
      'name': 'Kasir Toko',
      'username': 'kasir',
      'email': 'kasir@transistock.test',
      'role': 'kasir',
    }),
  });

  final auth = AuthService(
    httpClient: client ?? MockClient((_) async => http.Response('{}', 200)),
  );
  await auth.restoreSession();

  return auth;
}

void main() {
  test('mengirim header Authorization: Bearer <token>', () async {
    final auth = await _authWithSession(token: 'token-lama');

    String? authorization;
    final client = MockClient((request) async {
      authorization = request.headers['Authorization'];

      return http.Response(
        jsonEncode(
          _envelope(
            data: [
              {
                'id': 1,
                'name': 'Kaos',
                'sku': 'PKL-001',
                'price': 65000,
                'stock': 5,
              },
            ],
          ),
        ),
        200,
      );
    });

    final api = ApiClient(
      httpClient: client,
      authService: auth,
      baseUrl: _baseUrl,
    );

    final result = await api.get('/products.php');

    expect(authorization, 'Bearer token-lama');
    expect(result.dataList, hasLength(1));
    expect(result.dataList.first['name'], 'Kaos');
  });

  test('401 memicu refresh token lalu mengulang request sekali', () async {
    var productRequests = 0;
    var refreshRequests = 0;
    final tokensSeen = <String?>[];

    const String tokenBaru = 'token-baru';
    const String refreshBaru = 'refresh-baru';

    final client = MockClient((request) async {
      if (request.url.path.endsWith('/refresh.php')) {
        refreshRequests++;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['refresh_token'], isNotEmpty);

        return http.Response(
          jsonEncode(
            _envelope(
              data: {
                'token': tokenBaru,
                'refresh_token': refreshBaru,
                'expires_at': DateTime.now()
                    .add(const Duration(hours: 1))
                    .toIso8601String(),
                'user': {'id': 3, 'name': 'Kasir Toko', 'username': 'kasir'},
              },
            ),
          ),
          200,
        );
      }

      productRequests++;
      tokensSeen.add(request.headers['Authorization']);

      if (productRequests == 1) {
        return http.Response(
          jsonEncode(
            _envelope(
              success: false,
              message: 'Token tidak valid atau sudah kedaluwarsa.',
              code: 'TOKEN_EXPIRED',
            ),
          ),
          401,
        );
      }

      return http.Response(
        jsonEncode(
          _envelope(
            data: [
              {
                'id': 1,
                'name': 'Kaos',
                'sku': 'PKL-001',
                'price': 65000,
                'stock': 5,
              },
            ],
          ),
        ),
        200,
      );
    });

    final auth = await _authWithSession(
      client: client,
      token: 'token-kedaluwarsa',
    );

    var unauthorizedCalls = 0;
    final api = ApiClient(
      httpClient: client,
      authService: auth,
      baseUrl: _baseUrl,
      onUnauthorized: () => unauthorizedCalls++,
    );

    final result = await api.get('/products.php');

    expect(refreshRequests, 1);
    expect(productRequests, 2);
    expect(tokensSeen.first, 'Bearer token-kedaluwarsa');
    expect(tokensSeen.last, 'Bearer $tokenBaru');
    expect(unauthorizedCalls, 0);
    expect(result.dataList, hasLength(1));
  });

  test(
    '401 dengan refresh gagal menghapus sesi dan memanggil onUnauthorized',
    () async {
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/refresh.php')) {
          return http.Response(
            jsonEncode(
              _envelope(
                success: false,
                message: 'Refresh token tidak valid',
                code: 'REFRESH_TOKEN_INVALID',
              ),
            ),
            401,
          );
        }

        return http.Response(
          jsonEncode(
            _envelope(
              success: false,
              message: 'Token tidak valid atau sudah kedaluwarsa.',
              code: 'TOKEN_EXPIRED',
            ),
          ),
          401,
        );
      });

      final auth = await _authWithSession(
        client: client,
        token: 'token-kedaluwarsa',
      );

      var unauthorizedCalls = 0;
      final api = ApiClient(
        httpClient: client,
        authService: auth,
        baseUrl: _baseUrl,
        onUnauthorized: () => unauthorizedCalls++,
      );

      await expectLater(
        api.get('/products.php'),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            401,
          ),
        ),
      );

      expect(unauthorizedCalls, 1);
      expect(auth.isLoggedIn, isFalse);
    },
  );

  test('pesan error dari server diteruskan sebagai ApiException', () async {
    final auth = await _authWithSession();

    final client = MockClient((_) async {
      return http.Response(
        jsonEncode(
          _envelope(success: false, message: 'SKU sudah digunakan produk lain'),
        ),
        409,
      );
    });

    final api = ApiClient(
      httpClient: client,
      authService: auth,
      baseUrl: _baseUrl,
    );

    await expectLater(
      api.post('/products.php', body: {'sku': 'PKL-001'}),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'SKU sudah digunakan produk lain',
        ),
      ),
    );
  });

  test('error jaringan diubah menjadi pesan yang ramah', () async {
    final auth = await _authWithSession();

    final client = MockClient((_) async {
      throw http.ClientException('Connection refused');
    });

    final api = ApiClient(
      httpClient: client,
      authService: auth,
      baseUrl: _baseUrl,
    );

    await expectLater(
      api.get('/products.php'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          contains('Tidak dapat terhubung ke server'),
        ),
      ),
    );
  });
}
