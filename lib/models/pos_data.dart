import '../models/product.dart';

/// Data untuk halaman kasir (POS): daftar kasir + stok produk kasir terpilih.
class PosData {
  const PosData({this.cashiers = const [], this.products = const []});

  final List<UserSummary> cashiers;
  final List<Product> products;
}

/// Data ringkas kasir (id + nama) untuk dropdown.
class UserSummary {
  const UserSummary({required this.id, required this.name});

  final int id;
  final String name;
}
