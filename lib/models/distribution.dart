import '../utils/json_helpers.dart';

/// Model distribusi stok dari manager ke kasir.
class Distribution {
  const Distribution({
    required this.id,
    required this.managerId,
    required this.cashierId,
    required this.productId,
    required this.quantity,
    this.note = '',
    this.distributionDate,
    this.managerName = '',
    this.cashierName = '',
    this.productName = '',
    this.sku = '',
  });

  final int id;
  final int managerId;
  final int cashierId;
  final int productId;
  final int quantity;
  final String note;
  final DateTime? distributionDate;
  final String managerName;
  final String cashierName;
  final String productName;
  final String sku;

  factory Distribution.fromJson(Map<String, dynamic> json) {
    return Distribution(
      id: JsonHelpers.asInt(json['id']),
      managerId: JsonHelpers.asInt(json['manager_id']),
      cashierId: JsonHelpers.asInt(json['cashier_id']),
      productId: JsonHelpers.asInt(json['product_id']),
      quantity: JsonHelpers.asInt(json['quantity']),
      note: JsonHelpers.asString(json['note']),
      distributionDate: JsonHelpers.asDateTime(json['distribution_date']),
      managerName: JsonHelpers.asString(json['manager_name']),
      cashierName: JsonHelpers.asString(json['cashier_name']),
      productName: JsonHelpers.asString(json['product_name']),
      sku: JsonHelpers.asString(json['sku']),
    );
  }

  /// Payload untuk POST / PUT distribusi.
  Map<String, dynamic> toJson() {
    return {
      'manager_id': managerId,
      'cashier_id': cashierId,
      'product_id': productId,
      'quantity': quantity,
      'note': note,
    };
  }
}
