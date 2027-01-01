import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:asessment2/models/distribution.dart';
import 'package:asessment2/screens/distribution_form_screen.dart';
import 'package:asessment2/services/api_client.dart';
import 'package:asessment2/services/auth_service.dart';
import 'package:asessment2/services/distribution_service.dart';
import 'package:asessment2/services/option_service.dart';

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
      'categories': [],
      'products': [
        {
          'id': 1,
          'name': 'Kaos Polos',
          'sku': 'PKL-001',
          'price': 65000,
          'stock': 5,
        },
      ],
    },
  };
}

Map<String, dynamic> _distributionDetail() {
  return {
    'success': true,
    'message': 'Detail distribusi berhasil diambil',
    'data': {
      'id': 9,
      'manager_id': 2,
      'cashier_id': 3,
      'product_id': 1,
      'quantity': 2,
      'note': 'Stok awal',
      'distribution_date': '2026-01-06 08:00:00',
      'manager_name': 'Manager Toko',
      'cashier_name': 'Kasir Toko',
      'product_name': 'Kaos Polos',
      'sku': 'PKL-001',
    },
  };
}

void main() {
  testWidgets('menolak jumlah yang melebihi stok gudang lalu mengirim POST', (
    tester,
  ) async {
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
          'message': 'Distribusi stok berhasil disimpan',
          'data': {..._distributionDetail()['data'] as Map<String, dynamic>},
        }),
        201,
      );
    });

    final api = _apiClient(client);

    await tester.pumpWidget(
      MaterialApp(
        home: DistributionFormScreen(
          distributionService: DistributionService(client: api),
          optionService: OptionService(client: api),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Stok gudang hanya 5 unit -> minta 9 unit harus ditolak validasi.
    await tester.enterText(find.byType(TextFormField).first, '9');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Distribusikan Stok'));
    await tester.pump();

    expect(find.text('Stok tersedia hanya 5'), findsOneWidget);
    expect(sentMethod, isNull);

    await tester.enterText(find.byType(TextFormField).first, '3');
    await tester.enterText(find.byType(TextFormField).last, 'Kirim pagi');
    await tester.tap(find.widgetWithText(ElevatedButton, 'Distribusikan Stok'));
    await tester.pumpAndSettle();

    expect(sentMethod, 'POST');
    expect(sentBody!['manager_id'], 2);
    expect(sentBody!['cashier_id'], 3);
    expect(sentBody!['product_id'], 1);
    expect(sentBody!['quantity'], 3);
    expect(sentBody!['note'], 'Kirim pagi');

    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('mode ubah memuat detail distribusi lewat GET ?id=', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(900, 1800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final requestedPaths = <String>[];

    final client = MockClient((request) async {
      requestedPaths.add(
        '${request.method} ${request.url.path}?${request.url.query}',
      );

      if (request.url.path.endsWith('/options.php')) {
        return http.Response(jsonEncode(_optionsResponse()), 200);
      }

      return http.Response(jsonEncode(_distributionDetail()), 200);
    });

    final api = _apiClient(client);

    await tester.pumpWidget(
      MaterialApp(
        home: DistributionFormScreen(
          distribution: const Distribution(
            id: 9,
            managerId: 2,
            cashierId: 3,
            productId: 1,
            quantity: 2,
          ),
          distributionService: DistributionService(client: api),
          optionService: OptionService(client: api),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      requestedPaths.any(
        (path) => path.contains('GET') && path.contains('id=9'),
      ),
      isTrue,
    );

    final quantityField = tester.widget<EditableText>(
      find.byType(EditableText).first,
    );
    expect(quantityField.controller.text, '2');

    expect(find.text('Simpan Perubahan'), findsOneWidget);
  });
}
