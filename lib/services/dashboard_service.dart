import '../models/dashboard_stats.dart';
import 'api_client.dart';

/// Ringkasan angka untuk halaman dashboard.
class DashboardService {
  DashboardService({ApiClient? client})
    : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  /// `GET /stats.php`.
  Future<DashboardStats> fetchStats() async {
    final result = await _client.get('/stats.php');

    return DashboardStats.fromJson(result.dataMap);
  }
}
