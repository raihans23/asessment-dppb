import '../utils/json_helpers.dart';
import 'product.dart';
import 'transaction.dart';

/// Ringkasan angka untuk dashboard dari `GET /stats.php`.
class DashboardStats {
  const DashboardStats({
    this.totalProducts = 0,
    this.totalStock = 0,
    this.lowStockCount = 0,
    this.totalTransactions = 0,
    this.totalSales = 0,
    this.totalDistributions = 0,
    this.totalDistributed = 0,
    this.lowStockProducts = const [],
    this.recentTransactions = const [],
  });

  final int totalProducts;
  final int totalStock;
  final int lowStockCount;
  final int totalTransactions;
  final double totalSales;
  final int totalDistributions;
  final int totalDistributed;
  final List<Product> lowStockProducts;
  final List<Transaction> recentTransactions;

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    List<T> parseList<T>(dynamic raw, T Function(Map<String, dynamic>) parse) {
      if (raw is! List) {
        return <T>[];
      }

      return raw.whereType<Map<String, dynamic>>().map(parse).toList();
    }

    return DashboardStats(
      totalProducts: JsonHelpers.asInt(json['total_products']),
      totalStock: JsonHelpers.asInt(json['total_stock']),
      lowStockCount: JsonHelpers.asInt(json['low_stock_count']),
      totalTransactions: JsonHelpers.asInt(json['total_transactions']),
      totalSales: JsonHelpers.asDouble(json['total_sales']),
      totalDistributions: JsonHelpers.asInt(json['total_distributions']),
      totalDistributed: JsonHelpers.asInt(json['total_distributed']),
      lowStockProducts: parseList(json['low_stock_products'], Product.fromJson),
      recentTransactions: parseList(
        json['recent_transactions'],
        Transaction.fromJson,
      ),
    );
  }
}
