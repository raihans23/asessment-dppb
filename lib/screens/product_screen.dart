import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/product.dart';
import '../services/api_exception.dart';
import '../services/product_service.dart';
import '../utils/app_routes.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import '../widgets/logout_button.dart';
import '../widgets/product_card.dart';
import 'product_detail_screen.dart';
import 'product_form_screen.dart';

/// Halaman daftar produk: `ListView.builder` + pencarian + pull-to-refresh
/// + infinite scroll (pagination dari API).
class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, this.productService});

  final ProductService? productService;

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  late final ProductService _service =
      widget.productService ?? ProductService();

  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  final List<Product> _products = [];

  Timer? _debounce;
  int _page = 1;
  int _total = 0;
  bool _hasMore = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }

    final position = _scrollController.position;

    if (position.pixels >= position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      _loadFirstPage(search: value);
    });
  }

  Future<void> _loadFirstPage({String? search}) async {
    final query = search ?? _search;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _service.fetchProducts(
        search: query,
        page: 1,
        limit: AppConfig.pageSize,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _search = query;
        _products
          ..clear()
          ..addAll(result.items);
        _page = result.page;
        _total = result.total;
        _hasMore = result.hasMore;
        _isLoading = false;
      });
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

  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore) {
      return;
    }

    setState(() => _isLoadingMore = true);

    try {
      final result = await _service.fetchProducts(
        search: _search,
        page: _page + 1,
        limit: AppConfig.pageSize,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _products.addAll(result.items);
        _page = result.page;
        _total = result.total;
        _hasMore = result.hasMore;
        _isLoadingMore = false;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat halaman berikutnya: ${error.message}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _openForm({Product? product}) async {
    final saved = await Navigator.push<Product>(
      context,
      MaterialPageRoute<Product>(
        builder: (context) => ProductFormScreen(product: product),
      ),
    );

    if (saved != null && mounted) {
      await _loadFirstPage();
    }
  }

  Future<void> _openDetail(Product product) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) => ProductDetailScreen(
          product: product,
          heroTag: 'product-list-${product.id}',
        ),
      ),
    );

    if (changed == true && mounted) {
      await _loadFirstPage();
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus produk?'),
          content: Text(
            'Produk "${product.name}" akan dihapus permanen dari server.',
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

    try {
      await _service.deleteProduct(product.id);

      if (!mounted) {
        return;
      }

      messenger.showSnackBar(
        SnackBar(content: Text('Produk "${product.name}" berhasil dihapus')),
      );

      await _loadFirstPage();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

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
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Manajemen Produk',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Katalog grid',
            icon: const Icon(Icons.grid_view_rounded),
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.productGrid),
          ),
          const LogoutButton(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) {
                setState(() {});
                _onSearchChanged(value);
              },
              decoration: InputDecoration(
                hintText: 'Cari nama produk atau SKU...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                          _loadFirstPage(search: '');
                        },
                      ),
              ),
            ),
          ),
          if (!_isLoading && _errorMessage == null && _products.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  '$_total produk ditemukan',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            ),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildList() {
    if (_isLoading && _products.isEmpty) {
      return const LoadingView(message: 'Memuat produk...');
    }

    if (_errorMessage != null && _products.isEmpty) {
      return ErrorView(
        title: 'Gagal memuat produk',
        message: _errorMessage!,
        onRetry: _loadFirstPage,
      );
    }

    if (_products.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadFirstPage,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 80),
            EmptyView(
              icon: Icons.inventory_2_outlined,
              title: _search.isEmpty
                  ? 'Belum ada produk'
                  : 'Produk tidak ditemukan',
              subtitle: _search.isEmpty
                  ? 'Tekan tombol Tambah untuk menambahkan produk baru.'
                  : 'Coba kata kunci lain atau tarik layar untuk memuat ulang.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFirstPage,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        itemCount: _products.length + 1,
        itemBuilder: (context, index) {
          if (index == _products.length) {
            return _buildFooter();
          }

          final product = _products[index];

          return ProductCard(
            product: product,
            heroTag: 'product-list-${product.id}',
            onTap: () => _openDetail(product),
            onEdit: () => _openForm(product: product),
            onDelete: () => _deleteProduct(product),
          );
        },
      ),
    );
  }

  Widget _buildFooter() {
    if (_isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    if (_hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: TextButton(
            onPressed: _loadMore,
            child: const Text('Muat lebih banyak'),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Center(
        child: Text(
          'Semua $_total produk sudah ditampilkan',
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
      ),
    );
  }
}
