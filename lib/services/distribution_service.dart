
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class DistributionService {
  final String baseUrl =
      '${AppConfig.baseUrl}/distribution.php';

  Future<Map<String, dynamic>> getData() async {
    final response = await http.get(Uri.parse(baseUrl));

    final result = jsonDecode(response.body);

    if (response.statusCode == 200 &&
        result['success'] == true) {
      return Map<String, dynamic>.from(result['data']);
    }

    throw Exception(
      result['message'] ?? 'Gagal mengambil data distribusi',
    );
  }

  Future<void> distribute({
    required int managerId,
    required int cashierId,
    required int productId,
    required int quantity,
  }) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'manager_id': managerId,
        'cashier_id': cashierId,
        'product_id': productId,
        'quantity': quantity,
      }),
    );

    final result = jsonDecode(response.body);

    if (response.statusCode != 201 ||
        result['success'] != true) {
      throw Exception(
        result['message'] ?? 'Distribusi gagal',
      );
    }
  }
}
