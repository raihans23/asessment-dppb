import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/dashboard_stats.dart';
import '../services/api_exception.dart';
import '../services/auth_service.dart';
import '../services/dashboard_service.dart';
import '../utils/app_routes.dart';
import '../utils/formatters.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import '../widgets/logout_button.dart';
import '../widgets/stat_card.dart';
import 'product_detail_screen.dart';
import 'transaction_detail_screen.dart';

/// Halaman dashboard: ringkasan stok & penjualan dari `GET /stats.php`,
/// menu cepat, produk stok menipis, dan transaksi terbaru.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, this.dashboardService});

  final DashboardService? dashboardService;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final DashboardService _service =
      widget.dashboardService ?? DashboardService();

  DashboardStats? _stats;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final stats = await _service.fetchStats();

      if (!mounted) {
        return;
      }

      setState(() {
        _stats = stats;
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

  int _columnsFor(double width, {required int max}) {
    if (width >= 1000) {
      return max;
    }

    if (width >= 700) {
      return 3;
    }

    return 2;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'TransiStock',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: const [LogoutButton()],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _stats == null) {
      return const LoadingView(message: 'Memuat ringkasan...');
    }

    if (_errorMessage != null && _stats == null) {
      return ErrorView(
        title: 'Gagal memuat dashboard',
        message: _errorMessage!,
        onRetry: _loadStats,
      );
    }

    final stats = _stats!;

    return RefreshIndicator(
      onRefresh: _loadStats,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final statColumns = _columnsFor(width, max: 4);
          final menuColumns = _columnsFor(width, max: 4);

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              const _GreetingHeader(),
              const SizedBox(height: 16),
              _buildBanner(context),
              const SizedBox(height: 20),
              const _SectionTitle('Ringkasan Toko'),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 6,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: statColumns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: 74,
                ),
                itemBuilder: (context, index) {
                  final cards = [
                    StatCard(
                      title: 'Total Produk',
                      value: '${stats.totalProducts}',
                      icon: Icons.inventory_2_outlined,
                      color: AppTheme.primaryColor,
                    ),
                    StatCard(
                      title: 'Total Stok',
                      value: '${stats.totalStock}',
                      icon: Icons.warehouse_outlined,
                      color: Colors.teal,
                    ),
                    StatCard(
                      title: 'Stok Menipis',
                      value: '${stats.lowStockCount}',
                      icon: Icons.warning_amber_rounded,
                      color: Colors.orange,
                    ),
                    StatCard(
                      title: 'Transaksi',
                      value: '${stats.totalTransactions}',
                      icon: Icons.receipt_long_outlined,
                      color: Colors.deepPurple,
                    ),
                    StatCard(
                      title: 'Total Penjualan',
                      value: Formatters.rupiah(stats.totalSales),
                      icon: Icons.payments_outlined,
                      color: Colors.green,
                    ),
                    StatCard(
                      title: 'Distribusi Stok',
                      value: '${stats.totalDistributions}',
                      icon: Icons.local_shipping_outlined,
                      color: Colors.blue,
                    ),
                  ];

                  return cards[index];
                },
              ),
              const SizedBox(height: 22),
              const _SectionTitle('Menu Cepat'),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 4,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: menuColumns,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  mainAxisExtent: 92,
                ),
                itemBuilder: (context, index) {
                  final menus = [
                    _MenuShortcut(
                      label: 'Katalog Produk',
                      icon: Icons.grid_view_rounded,
                      route: AppRoutes.productGrid,
                    ),
                    _MenuShortcut(
                      label: 'Keranjang POS',
                      icon: Icons.point_of_sale_outlined,
                      route: AppRoutes.cart,
                    ),
                    _MenuShortcut(
                      label: 'Manajemen Produk',
                      icon: Icons.inventory_2_outlined,
                      route: AppRoutes.products,
                    ),
                    _MenuShortcut(
                      label: 'Distribusi Stok',
                      icon: Icons.local_shipping_outlined,
                      route: AppRoutes.distributions,
                    ),
                  ];

                  return menus[index];
                },
              ),
              if (stats.lowStockProducts.isNotEmpty) ...[
                const SizedBox(height: 22),
                const _SectionTitle('Stok Menipis'),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: stats.lowStockProducts.map((product) {
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.orange.shade50,
                          child: Icon(
                            Icons.warning_amber_rounded,
                            color: Colors.orange.shade700,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          '${product.sku} • stok ${product.stock} '
                          '(min ${product.minStock})',
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<bool>(
                              builder: (context) => ProductDetailScreen(
                                product: product,
                                heroTag: 'product-low-${product.id}',
                              ),
                            ),
                          );
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
              if (stats.recentTransactions.isNotEmpty) ...[
                const SizedBox(height: 22),
                const _SectionTitle('Transaksi Terbaru'),
                const SizedBox(height: 10),
                Card(
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: stats.recentTransactions.map((transaction) {
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.deepPurple.shade50,
                          child: const Icon(
                            Icons.receipt_long,
                            color: Colors.deepPurple,
                            size: 20,
                          ),
                        ),
                        title: Text('Transaksi #${transaction.id}'),
                        subtitle: Text(
                          '${transaction.cashierName} • '
                          '${Formatters.dateTime(transaction.transactionDate)}',
                        ),
                        trailing: Text(
                          Formatters.rupiah(transaction.total),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute<bool>(
                              builder: (context) => TransactionDetailScreen(
                                transactionId: transaction.id,
                              ),
                            ),
                          );
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBanner(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: const LinearGradient(
          colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            top: -20,
            child: Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.12),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TransiStock Overview',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Kelola inventaris dan penjualan dalam satu aplikasi.',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.storefront_rounded,
                  color: Colors.white.withValues(alpha: 0.9),
                  size: 46,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sapaan untuk pengguna yang sedang login.
class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader();

  @override
  Widget build(BuildContext context) {
    final user = AuthService.instance.session?.user;
    final name = (user == null || user.name.isEmpty) ? 'Pengguna' : user.name;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Halo, $name',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          user == null || user.role.isEmpty
              ? 'Selamat datang kembali.'
              : 'Login sebagai ${user.role}.',
          style: const TextStyle(color: Colors.grey),
        ),
      ],
    );
  }
}

/// Judul seksi.
class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );
  }
}

/// Satu menu cepat di dashboard.
class _MenuShortcut extends StatelessWidget {
  const _MenuShortcut({
    required this.label,
    required this.icon,
    required this.route,
  });

  final String label;
  final IconData icon;
  final String route;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => Navigator.pushNamed(context, route),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppTheme.primaryColor, size: 26),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
