import '../utils/json_helpers.dart';

/// Model produk. Dipakai untuk list, detail, katalog grid, dan stok kasir.
class Product {
  const Product({
    required this.id,
    this.categoryId,
    this.categoryName,
    required this.name,
    required this.sku,
    this.description = '',
    required this.price,
    required this.stock,
    this.minStock = 0,
    this.imageUrl,
  });

  final int id;
  final int? categoryId;
  final String? categoryName;
  final String name;
  final String sku;
  final String description;
  final double price;
  final int stock;
  final int minStock;
  final String? imageUrl;

  /// Stok menipis jika berada di bawah atau sama dengan batas minimum.
  bool get isLowStock => stock <= minStock;

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: JsonHelpers.asInt(json['id']),
      categoryId: JsonHelpers.asNullableInt(json['category_id']),
      categoryName: JsonHelpers.asNullableString(json['category_name']),
      name: JsonHelpers.asString(json['name']),
      sku: JsonHelpers.asString(json['sku']),
      description: JsonHelpers.asString(json['description']),
      price: JsonHelpers.asDouble(json['price']),
      stock: JsonHelpers.asInt(json['stock']),
      minStock: JsonHelpers.asInt(json['min_stock']),
      imageUrl: JsonHelpers.asNullableString(json['image_url']),
    );
  }

  /// Payload untuk POST / PUT produk.
  Map<String, dynamic> toJson() {
    return {
      'category_id': categoryId,
      'name': name,
      'sku': sku,
      'description': description,
      'price': price,
      'stock': stock,
      'min_stock': minStock,
      'image_url': imageUrl,
    };
  }
}
