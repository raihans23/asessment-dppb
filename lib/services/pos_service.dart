import '../models/pos_data.dart';
import '../models/product.dart';
import '../utils/json_helpers.dart';
import 'api_client.dart';

/// Data halaman kasir (POS): daftar kasir dan stok produk per kasir.
class PosService {
  PosService({ApiClient? client}) : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  /// `GET /cashier_products.php?cashier_id=`.
  Future<PosData> fetchCashierData({int? cashierId}) async {
    final result = await _client.get(
      '/cashier_products.php',
      query: {if (cashierId != null) 'cashier_id': '$cashierId'},
    );

    final data = result.dataMap;
    final rawCashiers = data['cashiers'];
    final rawProducts = data['products'];

    return PosData(
      cashiers: rawCashiers is List
          ? rawCashiers.whereType<Map<String, dynamic>>().map((item) {
              return UserSummary(
                id: JsonHelpers.asInt(item['id']),
                name: JsonHelpers.asString(item['name']),
              );
            }).toList()
          : const [],
      products: rawProducts is List
          ? rawProducts
                .whereType<Map<String, dynamic>>()
                .map(Product.fromJson)
                .toList()
          : const [],
    );
  }
}
