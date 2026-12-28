import '../config/app_config.dart';
import '../models/paged_result.dart';
import '../models/product.dart';
import 'api_client.dart';

/// Semua pemanggilan API untuk resource produk.
class ProductService {
  ProductService({ApiClient? client}) : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  /// `GET /products.php` (list + search + pagination).
  Future<PagedResult<Product>> fetchProducts({
    String search = '',
    int? categoryId,
    int page = 1,
    int limit = AppConfig.pageSize,
  }) async {
    final result = await _client.get(
      '/products.php',
      query: {
        if (search.trim().isNotEmpty) 'search': search.trim(),
        if (categoryId != null) 'category_id': '$categoryId',
        'page': '$page',
        'limit': '$limit',
      },
    );

    return PagedResult<Product>.fromApiResponse(
      result.dataList,
      result.meta,
      Product.fromJson,
    );
  }

  /// `GET /products.php?id=` (detail).
  Future<Product> fetchProduct(int id) async {
    final result = await _client.get('/products.php', query: {'id': '$id'});

    return Product.fromJson(result.dataMap);
  }

  /// `POST /products.php` (tambah).
  Future<Product> createProduct(Product product) async {
    final result = await _client.post('/products.php', body: product.toJson());

    return Product.fromJson(result.dataMap);
  }

  /// `PUT /products.php?id=` (ubah).
  Future<Product> updateProduct(Product product) async {
    final result = await _client.put(
      '/products.php',
      query: {'id': '${product.id}'},
      body: product.toJson(),
    );

    return Product.fromJson(result.dataMap);
  }

  /// `DELETE /products.php?id=` (hapus).
  Future<void> deleteProduct(int id) async {
    await _client.delete('/products.php', query: {'id': '$id'});
  }
}
