import '../utils/json_helpers.dart';

/// Hasil list berpaginasi dari API (`data` berupa list + `meta`).
class PagedResult<T> {
  const PagedResult({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final List<T> items;
  final int page;
  final int limit;
  final int total;
  final int totalPages;

  /// Masih ada halaman berikutnya?
  bool get hasMore => page < totalPages;

  /// Bangun dari list item + meta paginasi.
  factory PagedResult.fromApiResponse(
    List<Map<String, dynamic>> items,
    Map<String, dynamic>? meta,
    T Function(Map<String, dynamic>) parseItem,
  ) {
    return PagedResult<T>(
      items: items.map(parseItem).toList(),
      page: JsonHelpers.asInt(meta?['page'], fallback: 1),
      limit: JsonHelpers.asInt(meta?['limit']),
      total: JsonHelpers.asInt(meta?['total']),
      totalPages: JsonHelpers.asInt(meta?['total_pages']),
    );
  }
}
