import '../utils/json_helpers.dart';

/// Kategori produk (untuk dropdown form produk).
class Category {
  const Category({required this.id, required this.name});

  final int id;
  final String name;

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: JsonHelpers.asInt(json['id']),
      name: JsonHelpers.asString(json['name']),
    );
  }
}
