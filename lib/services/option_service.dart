import '../models/api_options.dart';
import 'api_client.dart';

/// Data referensi untuk dropdown form (manager, kasir, kategori, produk).
class OptionService {
  OptionService({ApiClient? client}) : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  /// `GET /options.php`.
  Future<ApiOptions> fetchOptions() async {
    final result = await _client.get('/options.php');

    return ApiOptions.fromJson(result.dataMap);
  }
}
