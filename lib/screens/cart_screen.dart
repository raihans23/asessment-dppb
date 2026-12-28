
import 'package:flutter/material.dart';
import '../services/cart_service.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final CartService service = CartService();

  final TextEditingController paymentController =
      TextEditingController();

  List<Map<String, dynamic>> cashiers = [];
  List<Map<String, dynamic>> products = [];

  // Keranjang menggunakan Map berdasarkan ID produk.
  final Map<int, Map<String, dynamic>> cart = {};

  int? selectedCashier;
  int? selectedProduct;

  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadCashiers();
  }

  @override
  void dispose() {
    paymentController.dispose();
    super.dispose();
  }

  // Menghitung total harga.
  double get total {
    double result = 0;

    for (final item in cart.values) {
      result +=
          (item['price'] as double) *
          (item['quantity'] as int);
    }

    return result;
  }

  // Menghitung jumlah barang.
  int get totalItems {
    return cart.values.fold<int>(
      0,
      (sum, item) => sum + (item['quantity'] as int),
    );
  }

  // Format angka menjadi Rupiah.
  String rupiah(dynamic value) {
    final number =
        (double.tryParse(value.toString()) ?? 0)
            .toStringAsFixed(0);

    final formatted = number.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp$formatted';
  }

  // Mengambil data kasir.
  Future<void> loadCashiers() async {
    setState(() {
      isLoading = true;
    });

    try {
      final data = await service.getCashierData();

      if (!mounted) return;

      setState(() {
        cashiers = List<Map<String, dynamic>>.from(
          data['cashiers'] ?? [],
        );

        isLoading = false;

        if (cashiers.isNotEmpty) {
          selectedCashier =
              int.parse(cashiers.first['id'].toString());
        }
      });

      if (selectedCashier != null) {
        await loadProducts();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      showMessage('Gagal memuat kasir: $e');
    }
  }

  // Mengambil produk berdasarkan kasir yang dipilih.
  Future<void> loadProducts() async {
    if (selectedCashier == null) return;

    try {
      final data = await service.getCashierData(
        cashierId: selectedCashier,
      );

      if (!mounted) return;

      setState(() {
        products = List<Map<String, dynamic>>.from(
          data['products'] ?? [],
        );

        selectedProduct = products.isEmpty
            ? null
            : int.parse(products.first['id'].toString());
      });
    } catch (e) {
      if (!mounted) return;

      showMessage('Gagal mengambil stok produk: $e');
    }
  }

  // Mengganti kasir.
  void changeCashier(int? value) async {
    if (value == null) return;

    setState(() {
      selectedCashier = value;
      selectedProduct = null;
      products = [];
      cart.clear();
      paymentController.clear();
    });

    await loadProducts();
  }

  // Menambahkan produk ke keranjang.
  void addProduct() {
    if (selectedProduct == null) {
      showMessage('Pilih produk terlebih dahulu');
      return;
    }

    final product = products.firstWhere(
      (item) =>
          int.parse(item['id'].toString()) == selectedProduct,
    );

    final id = int.parse(product['id'].toString());
    final stock = int.parse(product['stock'].toString());

    if (cart.containsKey(id)) {
      final currentQuantity =
          cart[id]!['quantity'] as int;

      if (currentQuantity >= stock) {
        showMessage('Jumlah melebihi stok kasir');
        return;
      }

      setState(() {
        cart[id]!['quantity'] = currentQuantity + 1;
      });
    } else {
      setState(() {
        cart[id] = {
          'product_id': id,
          'name': product['name'].toString(),
          'sku': product['sku'].toString(),
          'price': double.parse(product['price'].toString()),
          'quantity': 1,
          'stock': stock,
        };
      });
    }

    showMessage('Produk berhasil ditambahkan');
  }

  // Menambah atau mengurangi jumlah produk.
  void updateQuantity(int id, int change) {
    final item = cart[id];

    if (item == null) return;

    final newQuantity =
        (item['quantity'] as int) + change;

    if (newQuantity <= 0) {
      setState(() {
        cart.remove(id);
      });
      return;
    }

    if (newQuantity > (item['stock'] as int)) {
      showMessage('Stok produk tidak mencukupi');
      return;
    }

    setState(() {
      item['quantity'] = newQuantity;
    });
  }

  // Menghapus produk dari keranjang.
  void removeProduct(int id) {
    setState(() {
      cart.remove(id);
    });

    showMessage('Produk dihapus dari keranjang');
  }

  // Menampilkan pesan.
  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Tombol batal untuk kembali ke halaman sebelumnya.
  Future<void> cancelCheckout() async {
    if (isSaving) return;

    // Jika keranjang kosong, langsung kembali.
    if (cart.isEmpty) {
      Navigator.pop(context);
      return;
    }

    // Jika keranjang berisi produk, minta konfirmasi.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Batalkan Transaksi?'),
          content: const Text(
            'Produk yang sudah dimasukkan ke keranjang '
            'akan dibuang. Apakah kamu yakin ingin kembali?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Tidak'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Ya, Batalkan'),
            ),
          ],
        );
      },
    );

    if (confirmed == true && mounted) {
      Navigator.pop(context);
    }
  }

  // Proses checkout.
  Future<void> checkout() async {
    if (selectedCashier == null) {
      showMessage('Pilih kasir terlebih dahulu');
      return;
    }

    if (cart.isEmpty) {
      showMessage('Keranjang masih kosong');
      return;
    }

    final payment =
        double.tryParse(paymentController.text);

    if (payment == null || payment < total) {
      showMessage('Uang pembayaran tidak mencukupi');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Konfirmasi Pembayaran'),
          content: Text(
            'Total: ${rupiah(total)}\n'
            'Bayar: ${rupiah(payment)}\n'
            'Kembalian: ${rupiah(payment - total)}\n\n'
            'Simpan transaksi sekarang?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Bayar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    setState(() {
      isSaving = true;
    });

    try {
      final items = cart.values.map((item) {
        return {
          'product_id': item['product_id'],
          'quantity': item['quantity'],
        };
      }).toList();

      final result = await service.checkout(
        cashierId: selectedCashier!,
        payment: payment,
        items: items,
      );

      if (!mounted) return;

      final change = result['change_amount'];

      setState(() {
        cart.clear();
        paymentController.clear();
      });

      await loadProducts();

      if (!mounted) return;

      showMessage(
        'Transaksi #${result['transaction_id']} berhasil! '
        'Kembalian: ${rupiah(change)}',
      );
    } catch (e) {
      if (!mounted) return;

      showMessage('Transaksi gagal: $e');
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // Tampilan setiap produk dalam keranjang.
  Widget buildCartItem(
    int id,
    Map<String, dynamic> item,
  ) {
    final subtotal =
        (item['price'] as double) *
        (item['quantity'] as int);

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  child: Icon(Icons.inventory_2),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['name'].toString(),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        item['sku'].toString(),
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => removeProduct(id),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.red,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),

            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                Text(rupiah(item['price'])),

                Row(
                  children: [
                    IconButton(
                      onPressed: () =>
                          updateQuantity(id, -1),
                      icon: const Icon(
                        Icons.remove_circle_outline,
                      ),
                    ),
                    Text(
                      '${item['quantity']}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          updateQuantity(id, 1),
                      icon: const Icon(
                        Icons.add_circle_outline,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Subtotal: ${rupiah(subtotal)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableProducts = products;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang POS'),
        actions: [
          IconButton(
            onPressed: loadCashiers,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: loadProducts,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // PILIH KASIR
                  const Text(
                    'Pilih Kasir',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  DropdownButtonFormField<int>(
                    initialValue: selectedCashier,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                    items: cashiers.map((cashier) {
                      return DropdownMenuItem<int>(
                        value: int.parse(
                          cashier['id'].toString(),
                        ),
                        child: Text(
                          cashier['name'].toString(),
                        ),
                      );
                    }).toList(),
                    onChanged: changeCashier,
                  ),

                  const SizedBox(height: 20),

                  // PILIH PRODUK
                  const Text(
                    'Tambah Produk',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  if (availableProducts.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Belum ada stok produk untuk kasir ini. '
                          'Silakan lakukan distribusi stok terlebih dahulu.',
                        ),
                      ),
                    )
                  else
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            initialValue: selectedProduct,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              labelText: 'Produk',
                            ),
                            items: availableProducts.map((p) {
                              return DropdownMenuItem<int>(
                                value: int.parse(
                                  p['id'].toString(),
                                ),
                                child: Text(
                                  '${p['name']} (${p['stock']})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setState(() {
                                selectedProduct = value;
                              });
                            },
                          ),
                        ),

                        const SizedBox(width: 8),

                        ElevatedButton(
                          onPressed: addProduct,
                          child: const Icon(Icons.add),
                        ),
                      ],
                    ),

                  const SizedBox(height: 24),

                  // KERANJANG
                  Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Daftar Keranjang',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text('$totalItems barang'),
                    ],
                  ),

                  const SizedBox(height: 12),

                  if (cart.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(
                        child: Column(
                          children: [
                            Icon(
                              Icons.shopping_cart_outlined,
                              size: 55,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 10),
                            Text('Keranjang masih kosong'),
                          ],
                        ),
                      ),
                    )
                  else
                    ...cart.entries.map(
                      (entry) => buildCartItem(
                        entry.key,
                        entry.value,
                      ),
                    ),

                  const SizedBox(height: 20),

                  // PEMBAYARAN
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Ringkasan Pembayaran',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 16),

                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total Belanja'),
                              Text(
                                rupiah(total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20,
                                  color: Colors.deepPurple,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          TextField(
                            controller: paymentController,
                            keyboardType:
                                TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Uang Pembayaran',
                              prefixText: 'Rp ',
                              border: OutlineInputBorder(),
                            ),
                          ),

                          const SizedBox(height: 16),

                          // TOMBOL BATAL DAN BAYAR
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: isSaving
                                      ? null
                                      : cancelCheckout,
                                  icon: const Icon(
                                    Icons.close,
                                  ),
                                  label: const Text('Batal'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.red,
                                    padding:
                                        const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                  ),
                                ),
                              ),

                              const SizedBox(width: 12),

                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: isSaving ||
                                          cart.isEmpty
                                      ? null
                                      : checkout,
                                  icon: const Icon(
                                    Icons.payments,
                                  ),
                                  label: Text(
                                    isSaving
                                        ? 'Memproses...'
                                        : 'Bayar Sekarang',
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        Colors.deepPurple,
                                    foregroundColor: Colors.white,
                                    padding:
                                        const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
