import 'package:material_ui/material_ui.dart';

import 'config/app_config.dart';
import 'config/app_theme.dart';
import 'screens/cart_screen.dart';
import 'screens/distribution_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/product_grid_screen.dart';
import 'screens/product_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/transaction_screen.dart';
import 'utils/app_navigator.dart';
import 'utils/app_routes.dart';
import 'screens/manager_dashboard_screen.dart';

void main() {
  runApp(const TransiStockApp());
}

/// Titik masuk aplikasi: tema, route, dan halaman awal saja.
class TransiStockApp extends StatelessWidget {
  const TransiStockApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      navigatorKey: AppNavigator.navigatorKey,
      initialRoute: AppRoutes.splash,
      routes: {
        AppRoutes.splash: (context) => const SplashScreen(),
        AppRoutes.login: (context) => const LoginScreen(),
        AppRoutes.home: (context) => const HomeScreen(),
        AppRoutes.products: (context) => const ProductScreen(),
        AppRoutes.productGrid: (context) => const ProductGridScreen(),
        AppRoutes.cart: (context) => const CartScreen(),
        AppRoutes.transactions: (context) => const TransactionScreen(),
        AppRoutes.distributions: (context) => const DistributionScreen(),
        AppRoutes.managerDashboard: (context) => const ManagerDashboardScreen(),
      },
    );
  }
}
