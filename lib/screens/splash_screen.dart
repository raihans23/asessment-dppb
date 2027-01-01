import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../config/app_theme.dart';
import '../services/auth_service.dart';
import '../utils/app_routes.dart';

/// Halaman pembuka: cek token tersimpan (auto-login) lalu arahkan ke
/// dashboard atau halaman login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.authService});

  final AuthService? authService;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _controller.forward();

    _checkSession();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkSession() async {
    final auth = widget.authService ?? AuthService.instance;
    final session = await auth.restoreSession();

    // Beri waktu animasi pembuka selesai.
    await Future<void>.delayed(const Duration(milliseconds: 700));

    if (!mounted) {
      return;
    }

    Navigator.pushReplacementNamed(
      context,
      session != null ? AppRoutes.home : AppRoutes.login,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: FadeTransition(
          opacity: _fade,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.inventory_2_rounded,
                size: 84,
                color: AppTheme.primaryColor,
              ),
              const SizedBox(height: 16),
              const Text(
                AppConfig.appName,
                style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'Inventory & Point of Sale',
                style: TextStyle(color: Colors.grey),
              ),
              const SizedBox(height: 28),
              const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
