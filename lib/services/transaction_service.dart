
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';

class TransactionService {
  final String baseUrl =
      '${AppConfig.baseUrl}/transaction.php';

  Future<List<Map<String, dynamic>>> getTransactions() async {
    final response = await http.get(Uri.parse(baseUrl));

    final result = jsonDecode(response.body);

    if (response.statusCode == 200 &&
        result['success'] == true) {
      final List data = result['data'];

      return data
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    throw Exception(
      result['message'] ?? 'Gagal mengambil riwayat transaksi',
    );
  }
}
