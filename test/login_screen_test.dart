import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:asessment2/screens/login_screen.dart';
import 'package:asessment2/services/auth_service.dart';
import 'package:asessment2/utils/app_routes.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpLogin(WidgetTester tester, AuthService auth) async {
    await tester.pumpWidget(
      MaterialApp(
        routes: {
          AppRoutes.home: (context) =>
              const Scaffold(body: Text('Halaman Home')),
        },
        home: LoginScreen(authService: auth),
      ),
    );
  }

  testWidgets('menampilkan pesan validasi saat field masih kosong', (
    tester,
  ) async {
    final auth = AuthService(
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    );

    await pumpLogin(tester, auth);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pump();

    expect(find.text('Username/email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);
  });

  testWidgets('login berhasil menyimpan token dan membuka halaman home', (
    tester,
  ) async {
    final client = MockClient((request) async {
      expect(request.url.path, endsWith('/login.php'));

      return http.Response(
        jsonEncode({
          'success': true,
          'message': 'Login berhasil',
          'data': {
            'token': 'token-baru',
            'refresh_token': '***',
            'expires_at': DateTime.now()
                .add(const Duration(hours: 1))
                .toIso8601String(),
            'user': {
              'id': 3,
              'name': 'Kasir Toko',
              'username': 'kasir',
              'role': 'kasir',
            },
          },
        }),
        200,
      );
    });

    final auth = AuthService(httpClient: client);
    await pumpLogin(tester, auth);

    await tester.enterText(find.byType(TextFormField).at(0), 'kasir');
    await tester.enterText(find.byType(TextFormField).at(1), 'kasir123');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Halaman Home'), findsOneWidget);
    expect(auth.token, 'token-baru');

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), 'token-baru');

    // Biarkan SnackBar selesai sebelum test berakhir.
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('login gagal menampilkan SnackBar pesan error', (tester) async {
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
    await pumpLogin(tester, auth);

    await tester.enterText(find.byType(TextFormField).at(0), 'kasir');
    await tester.enterText(find.byType(TextFormField).at(1), 'salah');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Username/email atau password salah'), findsOneWidget);
    expect(find.text('Halaman Home'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
  });
}
