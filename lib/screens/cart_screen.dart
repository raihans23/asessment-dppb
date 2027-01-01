import 'package:material_ui/material_ui.dart';

import '../models/cart_line.dart';
import '../models/pos_data.dart';
import '../models/product.dart';
import '../models/transaction.dart';
import '../services/api_exception.dart';
import '../services/pos_service.dart';
import '../services/transaction_service.dart';
import '../utils/formatters.dart';
import '../widgets/cart_item_tile.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import '../widgets/logout_button.dart';

/// Halaman keranjang POS: pilih kasir, pilih produk dari stok kasir,
/// lalu checkout (POST transaksi) dengan konfirmasi AlertDialog.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key, this.posService, this.transactionService});

  final PosService? posService;
  final TransactionService? transactionService;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  late final PosService _posService = widget.posService ?? PosService();
  late final TransactionService _transactionService =
      widget.transactionService ?? TransactionService();

  final TextEditingController _paymentController = TextEditingController();
  final Map<int, CartLine> _cart = {};

  List<UserSummary> _cashiers = [];
  List<Product> _products = [];

  int? _cashierId;
  int? _productId;
  bool _isLoading = true;
  bool _isLoadingProducts = false;
  bool _isCheckingOut = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCashiers();
  }

  @override
  void dispose() {
    _paymentController.dispose();
    super.dispose();
  }

  double get _total =>
      _cart.values.fold<double>(0, (sum, line) => sum + line.subtotal);

  int get _totalItems =>
      _cart.values.fold<int>(0, (sum, line) => sum + line.quantity);

  Future<void> _loadCashiers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final data = await _posService.fetchCashierData();

      if (!mounted) {
        return;
      }

      setState(() {
        _cashiers = data.cashiers;
        _cashierId = _cashiers.isEmpty ? null : _cashiers.first.id;
        _isLoading = false;
      });

      if (_cashierId != null) {
        await _loadProducts();
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadProducts() async {
    if (_cashierId == null) {
      return;
    }

    setState(() => _isLoadingProducts = true);

    try {
      final data = await _posService.fetchCashierData(cashierId: _cashierId);

      if (!mounted) {
        return;
      }

      setState(() {
        _products = data.products;
        _isLoadingProducts = false;
        _productId = _products.any((product) => product.id == _productId)
            ? _productId
            : (_products.isEmpty ? null : _products.first.id);
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _isLoadingProducts = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat stok kasir: ${error.message}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _changeCashier(int? value) async {
    if (value == null) {
      return;
    }

    setState(() {
      _cashierId = value;
      _productId = null;
      _products = [];
      _cart.clear();
      _paymentController.clear();
    });

    await _loadProducts();
  }

  void _showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.red : null,
      ),
    );
  }

  void _addToCart() {
    final product = _selectedProduct;

    if (product == null) {
      _showMessage('Pilih produk terlebih dahulu', error: true);
      return;
    }

    final existing = _cart[product.id];

    if (existing != null) {
      if (existing.quantity >= product.stock) {
        _showMessage(
          'Jumlah melebihi stok kasir (${product.stock})',
          error: true,
        );
        return;
      }

      setState(() => existing.quantity++);
    } else {
      setState(() => _cart[product.id] = CartLine(product: product));
    }

    _showMessage('${product.name} ditambahkan ke keranjang');
  }

  Product? get _selectedProduct {
    for (final product in _products) {
      if (product.id == _productId) {
        return product;
      }
    }

    return null;
  }

  void _increase(CartLine line) {
    if (line.quantity >= line.product.stock) {
      _showMessage('Stok kasir tidak mencukupi', error: true);
      return;
    }

    setState(() => line.quantity++);
  }

  void _decrease(CartLine line) {
    if (line.quantity <= 1) {
      _remove(line.product.id);
      return;
    }

    setState(() => line.quantity--);
  }

  void _remove(int productId) {
    setState(() => _cart.remove(productId));
    _showMessage('Produk dihapus dari keranjang');
  }

  Future<void> _cancelCheckout() async {
    if (_isCheckingOut) {
      return;
    }

    if (_cart.isEmpty) {
      Navigator.of(context).maybePop();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Batalkan transaksi?'),
          content: const Text(
            'Produk yang sudah masuk keranjang akan dibuang. '
            'Apakah kamu yakin ingin kembali?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Tidak'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Ya, Batalkan'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _checkout() async {
    if (_cashierId == null) {
      _showMessage('Pilih kasir terlebih dahulu', error: true);
      return;
    }

    if (_cart.isEmpty) {
      _showMessage('Keranjang masih kosong', error: true);
      return;
    }

    final payment = double.tryParse(_paymentController.text.trim());

    if (payment == null || payment < _total) {
      _showMessage('Uang pembayaran tidak mencukupi', error: true);
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Konfirmasi Pembayaran'),
          content: Text(
            'Total: ${Formatters.rupiah(_total)}\n'
            'Bayar: ${Formatters.rupiah(payment)}\n'
            'Kembalian: ${Formatters.rupiah(payment - _total)}\n\n'
            'Simpan transaksi sekarang?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Bayar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) {
      return;
    }

    setState(() => _isCheckingOut = true);

    try {
      final transaction = await _transactionService.createTransaction(
        cashierId: _cashierId!,
        payment: payment,
        items: _cart.values
            .map(
              (line) => TransactionItem(
                productId: line.product.id,
                productName: line.product.name,
                sku: line.product.sku,
                quantity: line.quantity,
                price: line.product.price,
                subtotal: line.subtotal,
              ),
            )
            .toList(),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _cart.clear();
        _paymentController.clear();
        _isCheckingOut = false;
      });

      _showMessage(
        'Transaksi #${transaction.id} berhasil! '
        'Kembalian: ${Formatters.rupiah(transaction.changeAmount)}',
      );

      await _loadProducts();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _isCheckingOut = false);
      _showMessage('Transaksi gagal: ${error.message}', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Keranjang POS',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _loadCashiers,
          ),
          const LogoutButton(),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const LoadingView(message: 'Memuat data kasir...');
    }

    if (_errorMessage != null && _cashiers.isEmpty) {
      return ErrorView(
        title: 'Gagal memuat data kasir',
        message: _errorMessage!,
        onRetry: _loadCashiers,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadProducts,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 840;

          final formColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SectionLabel('Pilih Kasir'),
              DropdownButtonFormField<int>(
                initialValue: _cashiers.any((c) => c.id == _cashierId)
                    ? _cashierId
                    : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.person_outline),
                ),
                items: _cashiers
                    .map(
                      (cashier) => DropdownMenuItem<int>(
                        value: cashier.id,
                        child: Text(cashier.name),
                      ),
                    )
                    .toList(),
                onChanged: _changeCashier,
              ),
              const SizedBox(height: 18),
              const _SectionLabel('Tambah Produk'),
              if (_isLoadingProducts)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                )
              else if (_products.isEmpty)
                const Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: EdgeInsets.all(14),
                    child: Text(
                      'Belum ada stok produk untuk kasir ini. '
                      'Lakukan distribusi stok terlebih dahulu.',
                    ),
                  ),
                )
              else
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        initialValue: _products.any((p) => p.id == _productId)
                            ? _productId
                            : null,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Produk'),
                        items: _products
                            .map(
                              (product) => DropdownMenuItem<int>(
                                value: product.id,
                                child: Text(
                                  '${product.name} (${product.stock})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => _productId = value),
                      ),
                    ),
                    const SizedBox(width: 10),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _addToCart,
                        child: const Icon(Icons.add),
                      ),
                    ),
                  ],
                ),
            ],
          );

          final cartColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const _SectionLabel('Daftar Keranjang'),
                  Text(
                    '$_totalItems barang',
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_cart.isEmpty)
                const Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 28),
                    child: Column(
                      children: [
                        Icon(
                          Icons.shopping_cart_outlined,
                          size: 46,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 8),
                        Text('Keranjang masih kosong'),
                      ],
                    ),
                  ),
                )
              else
                ..._cart.values.map(
                  (line) => CartItemTile(
                    line: line,
                    onIncrease: () => _increase(line),
                    onDecrease: () => _decrease(line),
                    onRemove: () => _remove(line.product.id),
                  ),
                ),
              const SizedBox(height: 8),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Ringkasan Pembayaran',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Belanja'),
                          Text(
                            Formatters.rupiah(_total),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.deepPurple,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _paymentController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Uang Pembayaran',
                          prefixText: 'Rp ',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _isCheckingOut
                                  ? null
                                  : _cancelCheckout,
                              icon: const Icon(Icons.close),
                              label: const Text('Batal'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.red,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isCheckingOut || _cart.isEmpty
                                  ? null
                                  : _checkout,
                              icon: _isCheckingOut
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.payments),
                              label: Text(
                                _isCheckingOut
                                    ? 'Memproses...'
                                    : 'Bayar Sekarang',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: formColumn),
                    const SizedBox(width: 16),
                    Expanded(child: cartColumn),
                  ],
                )
              else ...[
                formColumn,
                const SizedBox(height: 18),
                cartColumn,
              ],
            ],
          );
        },
      ),
    );
  }
}

/// Label kecil di atas field.
class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
      ),
    );
  }
}
