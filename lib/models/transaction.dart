import '../utils/json_helpers.dart';

/// Satu item di dalam transaksi.
class TransactionItem {
  const TransactionItem({
    required this.productId,
    required this.productName,
    this.sku = '',
    required this.quantity,
    required this.price,
    required this.subtotal,
  });

  final int productId;
  final String productName;
  final String sku;
  final int quantity;
  final double price;
  final double subtotal;

  factory TransactionItem.fromJson(Map<String, dynamic> json) {
    return TransactionItem(
      productId: JsonHelpers.asInt(json['product_id']),
      productName: JsonHelpers.asString(json['product_name']),
      sku: JsonHelpers.asString(json['sku']),
      quantity: JsonHelpers.asInt(json['quantity']),
      price: JsonHelpers.asDouble(json['price']),
      subtotal: JsonHelpers.asDouble(json['subtotal']),
    );
  }

  /// Payload ringkas untuk POST transaksi.
  Map<String, dynamic> toJson() {
    return {'product_id': productId, 'quantity': quantity};
  }
}

/// Model transaksi penjualan.
class Transaction {
  const Transaction({
    required this.id,
    this.cashierId = 0,
    this.cashierName = '',
    required this.total,
    this.payment = 0,
    this.changeAmount = 0,
    this.note = '',
    this.transactionDate,
    this.items = const [],
  });

  final int id;
  final int cashierId;
  final String cashierName;
  final double total;
  final double payment;
  final double changeAmount;
  final String note;
  final DateTime? transactionDate;
  final List<TransactionItem> items;

  factory Transaction.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];

    return Transaction(
      id: JsonHelpers.asInt(json['id']),
      cashierId: JsonHelpers.asInt(json['cashier_id']),
      cashierName: JsonHelpers.asString(
        json['cashier_name'],
        fallback: 'Kasir',
      ),
      total: JsonHelpers.asDouble(json['total']),
      payment: JsonHelpers.asDouble(json['payment']),
      changeAmount: JsonHelpers.asDouble(json['change_amount']),
      note: JsonHelpers.asString(json['note']),
      transactionDate: JsonHelpers.asDateTime(json['transaction_date']),
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(TransactionItem.fromJson)
                .toList()
          : const [],
    );
  }
}
