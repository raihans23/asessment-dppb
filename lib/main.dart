import 'package:flutter/material.dart';
import 'config/app_theme.dart';
import 'utils/app_routes.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/product_screen.dart';
import 'screens/distribution_screen.dart';
import 'screens/cart_screen.dart';
import 'screens/transaction_screen.dart';

void main() {
  runApp(const TransiStockApp());
}

class TransiStockApp extends StatelessWidget {
  const TransiStockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TransiStock',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,

      initialRoute: AppRoutes.login,

      routes: {
        // Login
        AppRoutes.login: (context) =>
            const LoginScreen(),

        // Dashboard
        AppRoutes.dashboard: (context) =>
            const DashboardScreen(),

        // Manajemen Produk
        AppRoutes.products: (context) =>
            const ProductScreen(),

        // Keranjang POS
        AppRoutes.cart: (context) =>
            const CartScreen(),

        // Riwayat Transaksi
        AppRoutes.transactions: (context) =>
            const TransactionScreen(),

        // Distribusi Stok
        AppRoutes.distribution: (context) =>
            const DistributionScreen(),
      },
    );
  }
}
