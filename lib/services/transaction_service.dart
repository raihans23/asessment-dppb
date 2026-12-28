import '../config/app_config.dart';
import '../models/paged_result.dart';
import '../models/transaction.dart';
import 'api_client.dart';

/// Semua pemanggilan API untuk resource transaksi.
class TransactionService {
  TransactionService({ApiClient? client})
    : _client = client ?? ApiClient.instance;

  final ApiClient _client;

  /// `GET /transactions.php` (list + pagination).
  Future<PagedResult<Transaction>> fetchTransactions({
    int page = 1,
    int limit = AppConfig.pageSize,
  }) async {
    final result = await _client.get(
      '/transactions.php',
      query: {'page': '$page', 'limit': '$limit'},
    );

    return PagedResult<Transaction>.fromApiResponse(
      result.dataList,
      result.meta,
      Transaction.fromJson,
    );
  }

  /// `GET /transactions.php?id=` (detail).
  Future<Transaction> fetchTransaction(int id) async {
    final result = await _client.get('/transactions.php', query: {'id': '$id'});

    return Transaction.fromJson(result.dataMap);
  }

  /// `POST /transactions.php` (buat transaksi dari keranjang POS).
  Future<Transaction> createTransaction({
    required int cashierId,
    required double payment,
    required List<TransactionItem> items,
    String note = '',
  }) async {
    final result = await _client.post(
      '/transactions.php',
      body: {
        'cashier_id': cashierId,
        'payment': payment,
        'note': note,
        'items': items.map((item) => item.toJson()).toList(),
      },
    );

    return Transaction.fromJson(result.dataMap);
  }

  /// `PUT /transactions.php?id=` (ubah pembayaran & catatan).
  Future<Transaction> updateTransaction(
    int id, {
    required double payment,
    String note = '',
  }) async {
    final result = await _client.put(
      '/transactions.php',
      query: {'id': '$id'},
      body: {'payment': payment, 'note': note},
    );

    return Transaction.fromJson(result.dataMap);
  }

  /// `DELETE /transactions.php?id=` (hapus).
  Future<void> deleteTransaction(int id) async {
    await _client.delete('/transactions.php', query: {'id': '$id'});
  }
}
