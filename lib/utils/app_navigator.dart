import 'package:flutter/widgets.dart';

import 'app_routes.dart';

/// Navigator global agar service (di luar widget tree) bisa mengarahkan
/// pengguna kembali ke halaman login saat token kedaluwarsa (401).
class AppNavigator {
  const AppNavigator._();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static bool _navigating = false;

  /// Arahkan ke halaman login dan hapus seluruh riwayat navigasi.
  static void toLogin() {
    final state = navigatorKey.currentState;

    if (state == null || _navigating) {
      return;
    }

    _navigating = true;
    state.pushNamedAndRemoveUntil(AppRoutes.login, (route) => false);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _navigating = false;
    });
  }
}
