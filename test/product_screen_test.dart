import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:asessment2/screens/product_screen.dart';
import 'package:asessment2/services/api_client.dart';
import 'package:asessment2/services/auth_service.dart';
import 'package:asessment2/services/product_service.dart';
import 'package:asessment2/widgets/error_view.dart';
import 'package:asessment2/widgets/product_card.dart';

ProductService _productService(MockClient client) {
  return ProductService(
    client: ApiClient(
      httpClient: client,
      authService: AuthService(
        httpClient: MockClient((_) async => http.Response('{}', 200)),
      ),
      baseUrl: 'https://test.local/api',
      onUnauthorized: () {},
    ),
  );
}

Map<String, dynamic> _listResponse(List<Map<String, dynamic>> items) {
  return {
    'success': true,
    'message': 'Data produk berhasil diambil',
    'data': items,
    'meta': {
      'page': 1,
      'limit': 10,
      'total': items.length,
      'total_pages': items.isEmpty ? 0 : 1,
    },
  };
}

const Map<String, dynamic> _productA = {
  'id': 1,
  'category_id': 1,
  'category_name': 'Pakaian',
  'name': 'Kaos Polos Cotton Combed 30s',
  'sku': 'PKL-001',
  'description': 'Kaos polos',
  'price': 65000,
  'stock': 40,
  'min_stock': 10,
};

const Map<String, dynamic> _productB = {
  'id': 5,
  'category_id': 1,
  'category_name': 'Pakaian',
  'name': 'Sweater Rajut Crewneck',
  'sku': 'PKL-005',
  'description': 'Sweater',
  'price': 195000,
  'stock': 3,
  'min_stock': 5,
};

void main() {
  testWidgets('menampilkan produk dari API memakai ListView.builder', (
    tester,
  ) async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.queryParameters['page'], '1');

      return http.Response(
        jsonEncode(_listResponse([_productA, _productB])),
        200,
      );
    });

    await tester.pumpWidget(
      MaterialApp(home: ProductScreen(productService: _productService(client))),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ListView), findsOneWidget);
    expect(find.byType(ProductCard), findsNWidgets(2));
    expect(find.text('Kaos Polos Cotton Combed 30s'), findsOneWidget);
    expect(find.text('Sweater Rajut Crewneck'), findsOneWidget);
    expect(find.text('2 produk ditemukan'), findsOneWidget);
    expect(find.text('Semua 2 produk sudah ditampilkan'), findsOneWidget);
  });

  testWidgets('menampilkan ErrorView + tombol Coba Lagi saat gagal memuat', (
    tester,
  ) async {
    var calls = 0;

    final client = MockClient((request) async {
      calls++;

      if (calls == 1) {
        return http.Response(
          jsonEncode({'success': false, 'message': 'Server sedang gangguan'}),
          500,
        );
      }

      return http.Response(jsonEncode(_listResponse([_productA])), 200);
    });

    await tester.pumpWidget(
      MaterialApp(home: ProductScreen(productService: _productService(client))),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('Gagal memuat produk'), findsOneWidget);
    expect(find.text('Server sedang gangguan'), findsOneWidget);

    await tester.tap(find.widgetWithText(ElevatedButton, 'Coba Lagi'));
    await tester.pumpAndSettle();

    expect(find.byType(ErrorView), findsNothing);
    expect(find.text('Kaos Polos Cotton Combed 30s'), findsOneWidget);
  });

  testWidgets(
    'infinite scroll memuat halaman berikutnya saat digulir ke bawah',
    (tester) async {
      final requestedPages = <String>[];

      final client = MockClient((request) async {
        final page = request.url.queryParameters['page'] ?? '1';
        requestedPages.add(page);

        final start = page == '1' ? 1 : 11;
        final items = List.generate(10, (index) {
          final id = start + index;

          return {
            'id': id,
            'name': 'Produk $id',
            'sku': 'SKU-$id',
            'price': 10000,
            'stock': 5,
            'min_stock': 1,
          };
        });

        return http.Response(
          jsonEncode({
            'success': true,
            'message': 'Data produk berhasil diambil',
            'data': items,
            'meta': {
              'page': int.parse(page),
              'limit': 10,
              'total': 24,
              'total_pages': 3,
            },
          }),
          200,
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          home: ProductScreen(productService: _productService(client)),
        ),
      );
      await tester.pumpAndSettle();

      expect(requestedPages, ['1']);
      expect(find.text('Produk 1'), findsOneWidget);

      await tester.drag(find.byType(ListView), const Offset(0, -3000));
      await tester.pumpAndSettle();

      expect(requestedPages.contains('2'), isTrue);
      expect(find.text('Muat lebih banyak'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('Produk 11'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Produk 11'), findsOneWidget);
    },
  );

  testWidgets(
    'hapus produk meminta konfirmasi AlertDialog lalu memanggil DELETE',
    (tester) async {
      final requests = <String>[];

      final client = MockClient((request) async {
        requests.add('${request.method} ${request.url.path}');

        if (request.method == 'DELETE') {
          return http.Response(
            jsonEncode({'success': true, 'message': 'Produk berhasil dihapus'}),
            200,
          );
        }

        return http.Response(jsonEncode(_listResponse([_productA])), 200);
      });

      await tester.pumpWidget(
        MaterialApp(
          home: ProductScreen(productService: _productService(client)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();

      expect(find.text('Hapus produk?'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(requests.any((request) => request.startsWith('DELETE ')), isTrue);
      expect(find.textContaining('berhasil dihapus'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
    },
  );
}
