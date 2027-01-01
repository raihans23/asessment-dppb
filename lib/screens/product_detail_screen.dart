import 'package:material_ui/material_ui.dart';

import '../models/product.dart';
import '../services/api_exception.dart';
import '../services/product_service.dart';
import '../utils/formatters.dart';
import '../widgets/product_image.dart';
import 'product_form_screen.dart';

/// Halaman detail produk. Data produk dikirim dari halaman daftar/grid
/// lewat konstruktor, lalu disegarkan dengan `GET /products.php?id=`.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({
    super.key,
    required this.product,
    this.heroTag,
    this.productService,
  });

  final Product product;
  final String? heroTag;
  final ProductService? productService;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late final ProductService _service =
      widget.productService ?? ProductService();

  late Product _product = widget.product;
  bool _isRefreshing = false;
  bool _isDeleting = false;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _refreshDetail();
  }

  Future<void> _refreshDetail() async {
    setState(() => _isRefreshing = true);

    try {
      final fresh = await _service.fetchProduct(widget.product.id);

      if (!mounted) {
        return;
      }

      setState(() {
        _product = fresh;
        _isRefreshing = false;
      });
    } on ApiException {
      if (!mounted) {
        return;
      }

      // Tetap tampilkan data awal yang dikirim dari halaman daftar.
      setState(() => _isRefreshing = false);
    }
  }

  Future<void> _editProduct() async {
    final saved = await Navigator.push<Product>(
      context,
      MaterialPageRoute<Product>(
        builder: (context) => ProductFormScreen(product: _product),
      ),
    );

    if (saved != null && mounted) {
      setState(() {
        _product = saved;
        _changed = true;
      });
    }
  }

  Future<void> _deleteProduct() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus produk?'),
          content: Text(
            'Produk "${_product.name}" akan dihapus permanen dari server.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() => _isDeleting = true);

    try {
      await _service.deleteProduct(_product.id);

      messenger.showSnackBar(
        SnackBar(content: Text('Produk "${_product.name}" berhasil dihapus')),
      );
      navigator.pop(true);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _isDeleting = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus produk: ${error.message}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    final theme = Theme.of(context);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }

        Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Detail Produk'),
          actions: [
            IconButton(
              tooltip: 'Ubah produk',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _isDeleting ? null : _editProduct,
            ),
            IconButton(
              tooltip: 'Hapus produk',
              icon: const Icon(Icons.delete_outline),
              onPressed: _isDeleting ? null : _deleteProduct,
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _refreshDetail,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              if (_isRefreshing) const LinearProgressIndicator(minHeight: 2),
              SizedBox(
                width: double.infinity,
                height: 220,
                child: ProductImage(
                  imageUrl: product.imageUrl,
                  heroTag: widget.heroTag,
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(20),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            product.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: product.isLowStock
                                ? Colors.red.shade50
                                : Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            product.isLowStock ? 'Stok menipis' : 'Stok aman',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: product.isLowStock
                                  ? Colors.red.shade700
                                  : Colors.green.shade700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${product.sku} • ${product.categoryName ?? 'Tanpa kategori'}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      Formatters.rupiah(product.price),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Expanded(
                          child: _InfoTile(
                            label: 'Stok',
                            value: '${product.stock}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _InfoTile(
                            label: 'Min. Stok',
                            value: '${product.minStock}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _InfoTile(
                            label: 'ID',
                            value: '#${product.id}',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Deskripsi',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      product.description.isEmpty
                          ? 'Belum ada deskripsi untuk produk ini.'
                          : product.description,
                      style: const TextStyle(
                        color: Colors.black87,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _isDeleting ? null : _deleteProduct,
                            icon: const Icon(Icons.delete_outline),
                            label: const Text('Hapus'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.red,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: _isDeleting ? null : _editProduct,
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Ubah Produk'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kotak info kecil (label + nilai).
class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
