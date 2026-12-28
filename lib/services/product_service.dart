import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/product.dart';

class ProductService {
  final String baseUrl = '${AppConfig.baseUrl}/products.php';

  // GET: mengambil semua produk
  Future<List<Product>> getProducts({String search = ''}) async {
    final url = Uri.parse(baseUrl).replace(
      queryParameters: search.isEmpty
          ? null
          : {'search': search},
    );

    final response = await http.get(url);

    if (response.statusCode == 200) {
      final result = jsonDecode(response.body);

      if (result['success'] == true) {
        final List data = result['data'];

        return data.map((item) {
          return Product.fromJson(item);
        }).toList();
      }
    }

    throw Exception('Gagal mengambil data produk');
  }

  // POST: menambahkan produk
  Future<void> addProduct(Product product) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode(product.toJson()),
    );

    final result = jsonDecode(response.body);

    if (response.statusCode != 201 || result['success'] != true) {
      throw Exception(result['message'] ?? 'Gagal menambahkan produk');
    }
  }

  // PUT: memperbarui produk
  Future<void> updateProduct(Product product) async {
    final url = Uri.parse('$baseUrl?id=${product.id}');

    final response = await http.put(
      url,
      headers: {
        'Content-Type': 'application/json',
      },
      body: jsonEncode(product.toJson()),
    );

    final result = jsonDecode(response.body);

    if (response.statusCode != 200 || result['success'] != true) {
      throw Exception(result['message'] ?? 'Gagal memperbarui produk');
    }
  }

  // DELETE: menghapus produk
  Future<void> deleteProduct(int id) async {
    final url = Uri.parse('$baseUrl?id=$id');

    final response = await http.delete(url);

    final result = jsonDecode(response.body);

    if (response.statusCode != 200 || result['success'] != true) {
      throw Exception(result['message'] ?? 'Gagal menghapus produk');
    }
  }
}
