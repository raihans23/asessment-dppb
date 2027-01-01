import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:asessment2/models/product.dart';
import 'package:asessment2/screens/product_form_screen.dart';
import 'package:asessment2/services/api_client.dart';
import 'package:asessment2/services/auth_service.dart';
import 'package:asessment2/services/option_service.dart';
import 'package:asessment2/services/product_service.dart';

const String _baseUrl = 'https://test.local/api';

ApiClient _apiClient(MockClient client) {
  return ApiClient(
    httpClient: client,
    authService: AuthService(
      httpClient: MockClient((_) async => http.Response('{}', 200)),
    ),
    baseUrl: _baseUrl,
    onUnauthorized: () {},
  );
}

Map<String, dynamic> _optionsResponse() {
  return {
    'success': true,
    'message': 'Data referensi berhasil diambil',
    'data': {
      'managers': [
        {'id': 2, 'name': 'Manager Toko', 'username': 'manager'},
      ],
      'cashiers': [
        {'id': 3, 'name': 'Kasir Toko', 'username': 'kasir'},
      ],
      'categories': [
        {'id': 1, 'name': 'Pakaian'},
        {'id': 2, 'name': 'Elektronik'},
      ],
      'products': [
        {
          'id': 1,
          'name': 'Kaos Polos',
          'sku': 'PKL-001',
          'price': 65000,
          'stock': 10,
        },
      ],
    },
  };
}

void main() {
  testWidgets('menampilkan pesan validasi saat form kosong', (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final client = MockClient((request) async {
      if (request.url.path.endsWith('/options.php')) {
        return http.Response(jsonEncode(_optionsResponse()), 200);
      }

      return http.Response('{}', 200);
    });

    await tester.pumpWidget(
      MaterialApp(
        home: ProductFormScreen(
          productService: ProductService(client: _apiClient(client)),
          optionService: OptionService(client: _apiClient(client)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Produk'));
    await tester.pump();

    expect(find.text('Nama produk wajib diisi'), findsOneWidget);
    expect(find.text('SKU wajib diisi'), findsOneWidget);
    expect(find.text('Harga wajib diisi'), findsOneWidget);
    expect(find.text('Stok wajib diisi'), findsOneWidget);
  });

  testWidgets(
    'submit form mengirim POST /products.php dan mengembalikan produk',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 1800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      Map<String, dynamic>? sentBody;
      String? sentMethod;

      final client = MockClient((request) async {
        if (request.url.path.endsWith('/options.php')) {
          return http.Response(jsonEncode(_optionsResponse()), 200);
        }

        sentMethod = request.method;
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;

        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Produk berhasil ditambahkan',
            'data': {
              'id': 25,
              'category_id': sentBody!['category_id'],
              'name': sentBody!['name'],
              'sku': sentBody!['sku'],
              'description': sentBody!['description'],
              'price': sentBody!['price'],
              'stock': sentBody!['stock'],
              'min_stock': sentBody!['min_stock'],
              'image_url': sentBody!['image_url'],
            },
          }),
          201,
        );
      });

      Product? result;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      result = await Navigator.push<Product>(
                        context,
                        MaterialPageRoute<Product>(
                          builder: (context) => ProductFormScreen(
                            productService: ProductService(
                              client: _apiClient(client),
                            ),
                            optionService: OptionService(
                              client: _apiClient(client),
                            ),
                          ),
                        ),
                      );
                    },
                    child: const Text('Buka Form'),
                  ),
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Produk Uji Form');
      await tester.enterText(fields.at(1), 'UJI-001');
      await tester.enterText(fields.at(2), 'Dibuat dari widget test');
      await tester.enterText(fields.at(3), '45000');
      await tester.enterText(fields.at(4), '7');
      await tester.enterText(fields.at(5), '3');

      await tester.tap(find.widgetWithText(ElevatedButton, 'Tambah Produk'));
      await tester.pumpAndSettle();

      expect(sentMethod, 'POST');
      expect(sentBody!['name'], 'Produk Uji Form');
      expect(sentBody!['sku'], 'UJI-001');
      expect(sentBody!['price'], 45000);
      expect(sentBody!['stock'], 7);
      expect(sentBody!['min_stock'], 3);
      expect(sentBody!['image_url'], isNull);

      expect(result, isNotNull);
      expect(result!.id, 25);
      expect(result!.name, 'Produk Uji Form');

      // SnackBar sukses tampil sebelum halaman ditutup.
      await tester.pump(const Duration(seconds: 5));
    },
  );
}
