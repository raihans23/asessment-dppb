
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class CartService {
  final String productUrl =
      '${AppConfig.baseUrl}/cashier_products.php';

  final String transactionUrl =
      '${AppConfig.baseUrl}/transaction.php';

  // Mengambil data produk dan stok kasir
  Future<Map<String, dynamic>> getCashierData({
    int? cashierId,
  }) async {
    final uri = Uri.parse(productUrl).replace(
      queryParameters: cashierId == null
          ? null
          : {'cashier_id': cashierId.toString()},
    );

    final response = await http.get(uri);
    final result = jsonDecode(response.body);

    if (response.statusCode == 200 &&
        result['success'] == true) {
      return Map<String, dynamic>.from(result['data']);
    }

    throw Exception(
      result['message'] ?? 'Gagal mengambil stok kasir',
    );
  }

  // Proses checkout transaksi
  Future<Map<String, dynamic>> checkout({
    required int cashierId,
    required double payment,
    required List<Map<String, dynamic>> items,
  }) async {
    final response = await http.post(
      Uri.parse(transactionUrl),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'cashier_id': cashierId,
        'payment': payment,
        'items': items,
      }),
    );

    final result = jsonDecode(response.body);

    // Menerima status HTTP 200 sampai 299
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        result['success'] == true) {
      return Map<String, dynamic>.from(
        result['data'] ?? {},
      );
    }

    throw Exception(
      result['message'] ?? 'Transaksi gagal',
    );
  }
}
