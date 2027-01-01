import 'package:material_ui/material_ui.dart';

import '../config/app_theme.dart';
import '../models/distribution.dart';
import '../models/paged_result.dart';
import '../services/api_exception.dart';
import '../services/distribution_service.dart';
import '../services/product_service.dart';
import '../services/transaction_service.dart';
import '../utils/app_routes.dart';

class ManagerDashboardScreen extends StatefulWidget {
  const ManagerDashboardScreen({
    super.key,
    this.productService,
    this.distributionService,
    this.transactionService,
  });

  final ProductService? productService;
  final DistributionService? distributionService;
  final TransactionService? transactionService;

  @override
  State<ManagerDashboardScreen> createState() => _ManagerDashboardScreenState();
}

class _ManagerDashboardScreenState extends State<ManagerDashboardScreen> {
  late final ProductService _productService =
      widget.productService ?? ProductService();
  late final DistributionService _distributionService =
      widget.distributionService ?? DistributionService();
  late final TransactionService _transactionService =
      widget.transactionService ?? TransactionService();

  bool _isLoading = true;
  String? _errorMessage;

  int _totalProducts = 0;
  int _lowStockProducts = 0;
  int _totalDistributions = 0;
  int _totalTransactions = 0;

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  int _extractTotal(PagedResult<dynamic> page) {
    final dynamic p = page;
    try {
      final total = p.total;
      if (total is int) return total;
    } catch (_) {}
    try {
      final metaTotal = p.meta?['total'];
      if (metaTotal is int) return metaTotal;
    } catch (_) {}
    try {
      final items = p.items as List?;
      if (items != null) return items.length;
    } catch (_) {}
    return 0;
  }

  List<dynamic> _extractItems(PagedResult<dynamic> page) {
    final dynamic p = page;
    try {
      final items = p.items;
      if (items is List) return items;
    } catch (_) {}
    try {
      final data = p.data;
      if (data is List) return data;
    } catch (_) {}
    return const [];
  }

  Future<void> _loadDashboardData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Sesuaikan nama method ProductService & TransactionService jika di repo
      // kamu memakai nama selain fetchProducts / fetchTransactions.
      final dynamic prodSvc = _productService;
      final dynamic txSvc = _transactionService;

      final results = await Future.wait([
        prodSvc.fetchProducts(page: 1, limit: 100) as Future<dynamic>,
        _distributionService.fetchDistributions(page: 1, limit: 100),
        txSvc.fetchTransactions(page: 1, limit: 100) as Future<dynamic>,
      ]);

      final productsPage = results[0] as PagedResult<dynamic>;
      final distPage = results[1] as PagedResult<Distribution>;
      final txPage = results[2] as PagedResult<dynamic>;

      final products = _extractItems(productsPage);
      final lowStock = products.where((item) {
        try {
          final dynamic p = item;
          final stock = p.stock ?? p.quantity ?? 0;
          return (stock is num ? stock : 0) <= 5;
        } catch (_) {
          return false;
        }
      }).length;

      if (!mounted) return;
      setState(() {
        _totalProducts = _extractTotal(productsPage);
        _lowStockProducts = lowStock;
        _totalDistributions = _extractTotal(distPage);
        _totalTransactions = _extractTotal(txPage);
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Manager Console',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              'TransiStock • Pengawasan & CRUD',
              style: TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Muat Ulang Data',
            onPressed: _loadDashboardData,
            icon: const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Keluar',
            onPressed: () {
              Navigator.pushReplacementNamed(context, AppRoutes.login);
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Memuat ringkasan data manager...'),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.cloud_off,
                size: 64,
                color: AppTheme.dangerColor,
              ),
              const SizedBox(height: 12),
              const Text(
                'Gagal Memuat Dashboard',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _loadDashboardData,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadDashboardData,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF1E293B), Color(0xFF334155)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, Manager',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Pantau stok gudang, atur distribusi ke kasir, dan kelola data operasional secara terpusat.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _kpiCard(
                label: 'Total Produk',
                value: '$_totalProducts',
                icon: Icons.inventory_2_outlined,
                color: const Color(0xFF2563EB),
              ),
              _kpiCard(
                label: 'Stok Menipis (≤5)',
                value: '$_lowStockProducts',
                icon: Icons.warning_amber_rounded,
                color: AppTheme.dangerColor,
              ),
              _kpiCard(
                label: 'Total Distribusi',
                value: '$_totalDistributions',
                icon: Icons.local_shipping_outlined,
                color: const Color(0xFF0D9488),
              ),
              _kpiCard(
                label: 'Total Transaksi',
                value: '$_totalTransactions',
                icon: Icons.receipt_long_outlined,
                color: AppTheme.successColor,
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            'Modul CRUD Manager',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _menuTile(
            title: '1. Manajemen Produk',
            subtitle: 'GET daftar/detail, tambah, ubah & hapus produk',
            icon: Icons.inventory_2,
            color: const Color(0xFF2563EB),
            onTap: () => Navigator.pushNamed(context, AppRoutes.products),
          ),
          _menuTile(
            title: '2. Distribusi Stok',
            subtitle: 'Kelola pengiriman stok dari gudang ke kasir',
            icon: Icons.local_shipping,
            color: const Color(0xFF0D9488),
            onTap: () => Navigator.pushNamed(context, AppRoutes.distributions),
          ),
          _menuTile(
            title: '3. Riwayat Transaksi',
            subtitle: 'Pantau seluruh transaksi kasir (GET daftar & detail)',
            icon: Icons.receipt_long,
            color: AppTheme.successColor,
            onTap: () => Navigator.pushNamed(context, AppRoutes.transactions),
          ),
        ],
      ),
    );
  }

  Widget _kpiCard({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Icon(icon, color: color, size: 24),
          Text(
            value,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _menuTile({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          child: Icon(icon, color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
