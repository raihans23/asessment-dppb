class Product {
  final int id;
  final int? categoryId;
  final String name;
  final String sku;
  final String description;
  final double price;
  final int stock;
  final int minStock;
  final String? categoryName;

  Product({
    required this.id,
    this.categoryId,
    required this.name,
    required this.sku,
    required this.description,
    required this.price,
    required this.stock,
    required this.minStock,
    this.categoryName,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: int.parse(json['id'].toString()),
      categoryId: json['category_id'] == null
          ? null
          : int.parse(json['category_id'].toString()),
      name: json['name'] ?? '',
      sku: json['sku'] ?? '',
      description: json['description'] ?? '',
      price: double.parse(json['price'].toString()),
      stock: int.parse(json['stock'].toString()),
      minStock: int.parse(json['min_stock'].toString()),
      categoryName: json['category_name'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'category_id': categoryId,
      'name': name,
      'sku': sku,
      'description': description,
      'price': price,
      'stock': stock,
      'min_stock': minStock,
    };
  }
}
