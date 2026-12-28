import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asessment2/services/api_exception.dart';
import 'package:asessment2/services/auth_service.dart';

Map<String, dynamic> _loginPayload({
  String token = 'token-baru',
  String refreshToken = '***',
}) {
  return {
    'success': true,
    'message': 'Login berhasil',
    'data': {
      'token': token,
      'refresh_token': refreshToken,
      'token_type': 'Bearer',
      'expires_in': 3600,
      'expires_at': DateTime.now()
          .add(const Duration(hours: 1))
          .toIso8601String(),
      'user': {
        'id': 3,
        'name': 'Kasir Toko',
        'username': 'kasir',
        'email': 'kasir@transistock.test',
        'role': 'kasir',
      },
    },
  };
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('login mengirim kredensial dan menyimpan token ke perangkat', () async {
    late Map<String, dynamic> sentBody;

    final client = MockClient((request) async {
      expect(request.url.path, endsWith('/login.php'));
      sentBody = jsonDecode(request.body) as Map<String, dynamic>;

      return http.Response(jsonEncode(_loginPayload()), 200);
    });

    final auth = AuthService(httpClient: client);
    final session = await auth.login(username: 'kasir', password: 'kasir123');

    expect(sentBody['username'], 'kasir');
    expect(sentBody['password'], 'kasir123');
    expect(session.token, 'token-baru');
    expect(session.user.name, 'Kasir Toko');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), 'token-baru');
    expect(prefs.getString('auth_refresh_token'), '***');
    expect(prefs.getString('auth_user'), contains('Kasir Toko'));
  });

  test('login gagal melempar ApiException berisi pesan server', () async {
    final client = MockClient((_) async {
      return http.Response(
        jsonEncode({
          'success': false,
          'message': 'Username/email atau password salah',
          'code': 'INVALID_CREDENTIALS',
        }),
        401,
      );
    });

    final auth = AuthService(httpClient: client);

    await expectLater(
      auth.login(username: 'kasir', password: 'salah'),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Username/email atau password salah',
        ),
      ),
    );
    expect(auth.isLoggedIn, isFalse);
  });

  test('restoreSession mengembalikan sesi tersimpan (auto-login)', () async {
    SharedPreferences.setMockInitialValues({
      'auth_token': 'token-tersimpan',
      'auth_refresh_token': '***',
      'auth_expires_at': DateTime.now()
          .add(const Duration(hours: 1))
          .toIso8601String(),
      'auth_user': jsonEncode({
        'id': 3,
        'name': 'Kasir Toko',
        'username': 'kasir',
      }),
    });

    final auth = AuthService(
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );

    final session = await auth.restoreSession();

    expect(session, isNotNull);
    expect(session!.token, 'token-tersimpan');
    expect(auth.isLoggedIn, isTrue);
  });

  test(
    'restoreSession memperbarui token kedaluwarsa lewat refresh token',
    () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'token-kedaluwarsa',
        'auth_refresh_token': '***',
        'auth_expires_at': DateTime.now()
            .subtract(const Duration(minutes: 5))
            .toIso8601String(),
        'auth_user': jsonEncode({
          'id': 3,
          'name': 'Kasir Toko',
          'username': 'kasir',
        }),
      });

      final client = MockClient((request) async {
        expect(request.url.path, endsWith('/refresh.php'));
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['refresh_token'], '***');

        return http.Response(
          jsonEncode(_loginPayload(token: 'token-segar')),
          200,
        );
      });

      final auth = AuthService(httpClient: client);
      final session = await auth.restoreSession();

      expect(session, isNotNull);
      expect(session!.token, 'token-segar');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('auth_token'), 'token-segar');
    },
  );

  test(
    'logout mencabut token di server dan menghapus dari perangkat',
    () async {
      SharedPreferences.setMockInitialValues({
        'auth_token': 'token-aktif',
        'auth_refresh_token': '***',
        'auth_expires_at': DateTime.now()
            .add(const Duration(hours: 1))
            .toIso8601String(),
        'auth_user': jsonEncode({'id': 3, 'name': 'Kasir Toko'}),
      });

      String? logoutAuthorization;
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/logout.php')) {
          logoutAuthorization = request.headers['Authorization'];
        }

        return http.Response(
          jsonEncode({'success': true, 'message': 'Logout berhasil'}),
          200,
        );
      });

      final auth = AuthService(httpClient: client);
      await auth.restoreSession();
      await auth.logout();

      expect(logoutAuthorization, 'Bearer token-aktif');
      expect(auth.isLoggedIn, isFalse);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('auth_token'), isNull);
      expect(prefs.getString('auth_refresh_token'), isNull);
    },
  );
}
