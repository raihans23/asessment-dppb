import '../config/app_config.dart';
import '../models/distribution.dart';
import '../models/paged_result.dart';
import 'api_client.dart';

/// Semua pemanggilan API untuk resource distribusi stok.
class DistributionService {
  DistributionService({ApiClient? client})
    : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  /// `GET /distributions.php` (list + pagination).
  Future<PagedResult<Distribution>> fetchDistributions({
    int page = 1,
    int limit = AppConfig.pageSize,
  }) async {
    final result = await _client.get(
      '/distributions.php',
      query: {'page': '$page', 'limit': '$limit'},
    );

    return PagedResult<Distribution>.fromApiResponse(
      result.dataList,
      result.meta,
      Distribution.fromJson,
    );
  }

  /// `GET /distributions.php?id=` (detail).
  Future<Distribution> fetchDistribution(int id) async {
    final result = await _client.get(
      '/distributions.php',
      query: {'id': '$id'},
    );

    return Distribution.fromJson(result.dataMap);
  }

  /// `POST /distributions.php` (tambah).
  Future<Distribution> createDistribution(Distribution distribution) async {
    final result = await _client.post(
      '/distributions.php',
      body: distribution.toJson(),
    );

    return Distribution.fromJson(result.dataMap);
  }

  /// `PUT /distributions.php?id=` (ubah).
  Future<Distribution> updateDistribution(Distribution distribution) async {
    final result = await _client.put(
      '/distributions.php',
      query: {'id': '${distribution.id}'},
      body: distribution.toJson(),
    );

    return Distribution.fromJson(result.dataMap);
  }

  /// `DELETE /distributions.php?id=` (hapus).
  Future<void> deleteDistribution(int id) async {
    await _client.delete('/distributions.php', query: {'id': '$id'});
  }
}
