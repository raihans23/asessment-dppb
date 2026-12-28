import 'package:flutter_test/flutter_test.dart';

import 'package:asessment2/models/dashboard_stats.dart';
import 'package:asessment2/models/distribution.dart';
import 'package:asessment2/models/paged_result.dart';
import 'package:asessment2/models/product.dart';
import 'package:asessment2/models/transaction.dart';
import 'package:asessment2/utils/formatters.dart';
import 'package:asessment2/utils/validators.dart';

void main() {
  group('Product.fromJson', () {
    test('mem-parsing angka yang dikirim server sebagai string', () {
      final product = Product.fromJson({
        'id': '7',
        'category_id': '2',
        'category_name': 'Elektronik',
        'name': 'Power Bank 10.000 mAh',
        'sku': 'ELK-001',
        'description': 'Power bank cepat isi',
        'price': '145000.00',
        'stock': '30',
        'min_stock': '8',
        'image_url': 'https://picsum.photos/seed/ts-p06/600/400',
      });

      expect(product.id, 7);
      expect(product.categoryId, 2);
      expect(product.categoryName, 'Elektronik');
      expect(product.price, 145000);
      expect(product.stock, 30);
      expect(product.minStock, 8);
      expect(product.isLowStock, isFalse);
      expect(product.imageUrl, isNotNull);
    });

    test('menandai stok menipis saat stock <= min_stock', () {
      final product = Product.fromJson({
        'id': 5,
        'name': 'Sweater Rajut',
        'sku': 'PKL-005',
        'price': 195000,
        'stock': 3,
        'min_stock': 5,
      });

      expect(product.isLowStock, isTrue);
      expect(product.categoryId, isNull);
    });

    test('toJson mengirim field yang dipakai endpoint produk', () {
      const product = Product(
        id: 1,
        categoryId: 3,
        name: 'Topi',
        sku: 'AKS-001',
        description: 'Topi polos',
        price: 55000,
        stock: 10,
        minStock: 2,
        imageUrl: 'https://contoh.com/topi.jpg',
      );

      expect(product.toJson(), {
        'category_id': 3,
        'name': 'Topi',
        'sku': 'AKS-001',
        'description': 'Topi polos',
        'price': 55000.0,
        'stock': 10,
        'min_stock': 2,
        'image_url': 'https://contoh.com/topi.jpg',
      });
    });
  });

  group('Transaction.fromJson', () {
    test('mem-parsing daftar item transaksi', () {
      final transaction = Transaction.fromJson({
        'id': 1,
        'cashier_id': 3,
        'cashier_name': 'Kasir Toko',
        'total': 275000,
        'payment': 300000,
        'change_amount': 25000,
        'note': 'Transaksi contoh',
        'transaction_date': '2026-01-05 10:15:00',
        'items': [
          {
            'product_id': 1,
            'product_name': 'Kaos Polos',
            'sku': 'PKL-001',
            'quantity': 2,
            'price': 65000,
            'subtotal': 130000,
          },
        ],
      });

      expect(transaction.id, 1);
      expect(transaction.cashierName, 'Kasir Toko');
      expect(transaction.total, 275000);
      expect(transaction.items, hasLength(1));
      expect(transaction.items.first.productName, 'Kaos Polos');
      expect(transaction.items.first.subtotal, 130000);
      expect(transaction.transactionDate, DateTime(2026, 1, 5, 10, 15));
    });
  });

  group('Distribution.fromJson', () {
    test('mem-parsing relasi manager, kasir, dan produk', () {
      final distribution = Distribution.fromJson({
        'id': 9,
        'manager_id': 2,
        'cashier_id': 3,
        'product_id': 11,
        'quantity': 2,
        'note': 'Restock',
        'distribution_date': '2026-01-06 08:00:00',
        'manager_name': 'Manager Toko',
        'cashier_name': 'Kasir Toko',
        'product_name': 'Kabel Data USB-C 1m',
        'sku': 'ELK-006',
      });

      expect(distribution.managerName, 'Manager Toko');
      expect(distribution.cashierName, 'Kasir Toko');
      expect(distribution.quantity, 2);
      expect(distribution.toJson()['product_id'], 11);
    });
  });

  group('PagedResult', () {
    test('membaca meta paginasi dari API', () {
      final result = PagedResult<Product>.fromApiResponse(
        [
          {'id': 1, 'name': 'A', 'sku': 'A-1', 'price': 1000, 'stock': 1},
        ],
        {'page': 1, 'limit': 10, 'total': 24, 'total_pages': 3},
        Product.fromJson,
      );

      expect(result.items, hasLength(1));
      expect(result.total, 24);
      expect(result.hasMore, isTrue);
    });

    test('hasMore false di halaman terakhir', () {
      final result = PagedResult<Product>.fromApiResponse([], {
        'page': 3,
        'limit': 10,
        'total': 24,
        'total_pages': 3,
      }, Product.fromJson);

      expect(result.hasMore, isFalse);
    });
  });

  group('DashboardStats', () {
    test('mem-parsing ringkasan dan daftar pendukung', () {
      final stats = DashboardStats.fromJson({
        'total_products': 24,
        'total_stock': 500,
        'low_stock_count': 3,
        'total_transactions': 2,
        'total_sales': '460000.00',
        'total_distributions': 8,
        'total_distributed': 28,
        'low_stock_products': [
          {
            'id': 5,
            'name': 'Sweater',
            'sku': 'PKL-005',
            'stock': 3,
            'min_stock': 5,
          },
        ],
        'recent_transactions': [
          {'id': 1, 'total': 275000, 'cashier_name': 'Kasir Toko'},
        ],
      });

      expect(stats.totalProducts, 24);
      expect(stats.totalSales, 460000);
      expect(stats.lowStockProducts, hasLength(1));
      expect(stats.recentTransactions.first.cashierName, 'Kasir Toko');
    });
  });

  group('Formatters', () {
    test('rupiah memakai pemisah ribuan titik', () {
      expect(Formatters.rupiah(125000), 'Rp125.000');
      expect(Formatters.rupiah(1234567.8), 'Rp1.234.568');
      expect(Formatters.rupiah(0), 'Rp0');
    });

    test('dateTime memformat dd/MM/yyyy HH:mm', () {
      expect(
        Formatters.dateTime(DateTime(2026, 1, 5, 10, 15)),
        '05/01/2026 10:15',
      );
      expect(Formatters.dateTime(null), '-');
    });
  });

  group('Validators', () {
    test('required menolak string kosong', () {
      expect(Validators.required('', label: 'Nama'), 'Nama wajib diisi');
      expect(Validators.required('   ', label: 'Nama'), 'Nama wajib diisi');
      expect(Validators.required('Kaos'), isNull);
    });

    test('nonNegativeNumber menolak teks dan angka negatif', () {
      expect(
        Validators.nonNegativeNumber('abc', label: 'Harga'),
        'Harga harus berupa angka',
      );
      expect(
        Validators.nonNegativeNumber('-5', label: 'Harga'),
        'Harga tidak boleh negatif',
      );
      expect(Validators.nonNegativeNumber('65000', label: 'Harga'), isNull);
    });

    test('positiveInteger minimal 1', () {
      expect(
        Validators.positiveInteger('0', label: 'Jumlah'),
        'Jumlah minimal 1',
      );
      expect(
        Validators.positiveInteger('2.5', label: 'Jumlah'),
        'Jumlah harus berupa angka bulat',
      );
      expect(Validators.positiveInteger('3', label: 'Jumlah'), isNull);
    });

    test('optionalUrl menerima kosong dan menolak URL tanpa skema', () {
      expect(Validators.optionalUrl(''), isNull);
      expect(Validators.optionalUrl('picsum.photos/a'), isNotNull);
      expect(Validators.optionalUrl('https://picsum.photos/a'), isNull);
    });
  });
}
