import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../utils/app_navigator.dart';

/// Tombol logout untuk AppBar: minta konfirmasi (AlertDialog), hapus token,
/// lalu kembali ke halaman login.
class LogoutButton extends StatelessWidget {
  const LogoutButton({super.key, this.authService});

  final AuthService? authService;

  Future<void> _handleLogout(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Keluar dari aplikasi?'),
          content: const Text(
            'Token login akan dihapus dari perangkat ini. '
            'Kamu perlu login kembali untuk memakai aplikasi.',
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
              child: const Text('Logout'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    await (authService ?? AuthService.instance).logout();

    AppNavigator.toLogin();
    messenger.showSnackBar(const SnackBar(content: Text('Berhasil logout')));
  }

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Logout',
      icon: const Icon(Icons.logout),
      onPressed: () => _handleLogout(context),
    );
  }
}
