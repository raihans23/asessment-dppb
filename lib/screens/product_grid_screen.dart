import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/product.dart';
import '../services/api_exception.dart';
import '../services/product_service.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import '../widgets/product_grid_card.dart';
import 'product_detail_screen.dart';

/// Halaman katalog produk: `GridView.builder` dengan data dari API,
/// pencarian, pull-to-refresh, infinite scroll, dan jumlah kolom responsif
/// (ponsel 2 kolom, tablet/landscape lebih banyak).
class ProductGridScreen extends StatefulWidget {
  const ProductGridScreen({super.key, this.productService});

  final ProductService? productService;

  @override
  State<ProductGridScreen> createState() => _ProductGridScreenState();
}

class _ProductGridScreenState extends State<ProductGridScreen> {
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

    if (position.pixels >= position.maxScrollExtent - 240) {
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
        limit: AppConfig.gridPageSize,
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
        limit: AppConfig.gridPageSize,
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

  Future<void> _openDetail(Product product) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) => ProductDetailScreen(
          product: product,
          heroTag: 'product-grid-${product.id}',
        ),
      ),
    );

    if (changed == true && mounted) {
      await _loadFirstPage();
    }
  }

  int _columnsFor(double width) {
    if (width >= 1000) {
      return 5;
    }

    if (width >= 760) {
      return 4;
    }

    if (width >= 520) {
      return 3;
    }

    return 2;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Katalog Produk',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            icon: const Icon(Icons.refresh),
            onPressed: _loadFirstPage,
          ),
        ],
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
                hintText: 'Cari produk di katalog...',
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
                  'Menampilkan ${_products.length} dari $_total produk',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            ),
          Expanded(child: _buildGrid()),
        ],
      ),
    );
  }

  Widget _buildGrid() {
    if (_isLoading && _products.isEmpty) {
      return const LoadingView(message: 'Memuat katalog...');
    }

    if (_errorMessage != null && _products.isEmpty) {
      return ErrorView(
        title: 'Gagal memuat katalog',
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
              icon: Icons.grid_view_rounded,
              title: _search.isEmpty
                  ? 'Katalog masih kosong'
                  : 'Produk tidak ditemukan',
              subtitle: 'Tarik layar ke bawah untuk memuat ulang data.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFirstPage,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final columns = _columnsFor(constraints.maxWidth);

          return GridView.builder(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: _products.length + (_isLoadingMore ? 1 : 0),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (context, index) {
              if (index >= _products.length) {
                return const Center(
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                );
              }

              final product = _products[index];

              return ProductGridCard(
                product: product,
                heroTag: 'product-grid-${product.id}',
                onTap: () => _openDetail(product),
              );
            },
          );
        },
      ),
    );
  }
}
