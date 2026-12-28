import 'category.dart';
import 'product.dart';
import 'user.dart';

/// Data referensi dari `GET /options.php` untuk dropdown form.
class ApiOptions {
  const ApiOptions({
    this.managers = const [],
    this.cashiers = const [],
    this.categories = const [],
    this.products = const [],
  });

  final List<User> managers;
  final List<User> cashiers;
  final List<Category> categories;
  final List<Product> products;

  factory ApiOptions.fromJson(Map<String, dynamic> json) {
    List<T> parseList<T>(dynamic raw, T Function(Map<String, dynamic>) parse) {
      if (raw is! List) {
        return <T>[];
      }

      return raw.whereType<Map<String, dynamic>>().map(parse).toList();
    }

    return ApiOptions(
      managers: parseList(json['managers'], User.fromJson),
      cashiers: parseList(json['cashiers'], User.fromJson),
      categories: parseList(json['categories'], Category.fromJson),
      products: parseList(json['products'], Product.fromJson),
    );
  }
}
