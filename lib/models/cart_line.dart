import 'product.dart';

/// Satu baris keranjang di halaman POS (produk + jumlah).
class CartLine {
  CartLine({required this.product, this.quantity = 1});

  final Product product;
  int quantity;

  double get subtotal => product.price * quantity;
}
