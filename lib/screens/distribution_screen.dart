
import 'package:flutter/material.dart';

import '../services/distribution_service.dart';

class DistributionScreen extends StatefulWidget {
  const DistributionScreen({super.key});

  @override
  State<DistributionScreen> createState() =>
      _DistributionScreenState();
}

class _DistributionScreenState
    extends State<DistributionScreen> {

  final DistributionService service = DistributionService();

  final TextEditingController quantityController =
      TextEditingController();

  List<Map<String, dynamic>> managers = [];
  List<Map<String, dynamic>> cashiers = [];
  List<Map<String, dynamic>> products = [];
  List<Map<String, dynamic>> distributions = [];

  int? selectedManager;
  int? selectedCashier;
  int? selectedProduct;

  bool isLoading = true;
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  @override
  void dispose() {
    quantityController.dispose();
    super.dispose();
  }

  Future<void> loadData() async {
    setState(() {
      isLoading = true;
    });

    try {
      final data = await service.getData();

      if (!mounted) return;

      setState(() {
        managers = List<Map<String, dynamic>>.from(
          data['managers'] ?? [],
        );

        cashiers = List<Map<String, dynamic>>.from(
          data['cashiers'] ?? [],
        );

        products = List<Map<String, dynamic>>.from(
          data['products'] ?? [],
        );

        distributions = List<Map<String, dynamic>>.from(
          data['distributions'] ?? [],
        );

        if (managers.isNotEmpty &&
            !managers.any((e) => int.parse(e['id'].toString()) == selectedManager)) {
          selectedManager = int.parse(managers.first['id'].toString());
        }

        if (cashiers.isNotEmpty &&
            !cashiers.any((e) => int.parse(e['id'].toString()) == selectedCashier)) {
          selectedCashier = int.parse(cashiers.first['id'].toString());
        }

        final availableProducts = products.where(
          (e) => int.parse(e['stock'].toString()) > 0,
        ).toList();

        if (availableProducts.isNotEmpty &&
            !availableProducts.any((e) => int.parse(e['id'].toString()) == selectedProduct)) {
          selectedProduct = int.parse(availableProducts.first['id'].toString());
        } else if (availableProducts.isEmpty) {
          selectedProduct = null;
        }

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat data: $e'),
        ),
      );
    }
  }

  Future<void> submitDistribution() async {
    final quantity = int.tryParse(quantityController.text);

    if (selectedManager == null ||
        selectedCashier == null ||
        selectedProduct == null ||
        quantity == null ||
        quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lengkapi semua data dengan benar!'),
        ),
      );
      return;
    }

    final selected = products.firstWhere(
      (p) => int.parse(p['id'].toString()) == selectedProduct,
    );

    final stock = int.parse(selected['stock'].toString());

    if (quantity > stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Stok hanya tersedia $stock'),
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      await service.distribute(
        managerId: selectedManager!,
        cashierId: selectedCashier!,
        productId: selectedProduct!,
        quantity: quantity,
      );

      if (!mounted) return;

      quantityController.clear();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Distribusi stok berhasil!'),
          backgroundColor: Colors.green,
        ),
      );

      await loadData();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Distribusi gagal: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  Widget buildDropdown({
    required String label,
    required int? value,
    required List<Map<String, dynamic>> items,
    required ValueChanged<int?> onChanged,
  }) {
    return DropdownButtonFormField<int>(
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      items: items.map((item) {
        return DropdownMenuItem<int>(
          value: int.parse(item['id'].toString()),
          child: Text(item['name'].toString()),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }

  Widget buildDistributionCard(
    Map<String, dynamic> item,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.deepPurple.shade50,
          child: const Icon(
            Icons.local_shipping,
            color: Colors.deepPurple,
          ),
        ),
        title: Text(
          item['product_name']?.toString() ?? '-',
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(
          'Kasir: ${item['cashier_name'] ?? '-'}\n'
          'Manager: ${item['manager_name'] ?? '-'}',
        ),
        trailing: Text(
          '+${item['quantity']}',
          style: const TextStyle(
            color: Colors.green,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final availableProducts = products.where(
      (e) => int.parse(e['stock'].toString()) > 0,
    ).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Distribusi Stok'),
        actions: [
          IconButton(
            onPressed: loadData,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: loadData,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Form Distribusi Stok',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 20),

                          buildDropdown(
                            label: 'Pilih Manager',
                            value: selectedManager,
                            items: managers,
                            onChanged: (value) {
                              setState(() {
                                selectedManager = value;
                              });
                            },
                          ),

                          const SizedBox(height: 15),

                          buildDropdown(
                            label: 'Pilih Kasir',
                            value: selectedCashier,
                            items: cashiers,
                            onChanged: (value) {
                              setState(() {
                                selectedCashier = value;
                              });
                            },
                          ),

                          const SizedBox(height: 15),

                          buildDropdown(
                            label: 'Pilih Produk',
                            value: selectedProduct,
                            items: availableProducts,
                            onChanged: (value) {
                              setState(() {
                                selectedProduct = value;
                              });
                            },
                          ),

                          const SizedBox(height: 15),

                          if (selectedProduct != null)
                            Builder(
                              builder: (context) {
                                final product = products.firstWhere(
                                  (e) => int.parse(e['id'].toString()) == selectedProduct,
                                );

                                return Text(
                                  'Stok utama tersedia: ${product['stock']}',
                                  style: const TextStyle(
                                    color: Colors.green,
                                    fontWeight: FontWeight.w600,
                                  ),
                                );
                              },
                            ),

                          const SizedBox(height: 15),

                          TextField(
                            controller: quantityController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Jumlah Stok',
                              hintText: 'Masukkan jumlah stok',
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.inventory),
                            ),
                          ),

                          const SizedBox(height: 20),

                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: ElevatedButton.icon(
                              onPressed: isSaving ||
                                      managers.isEmpty ||
                                      cashiers.isEmpty ||
                                      availableProducts.isEmpty
                                  ? null
                                  : submitDistribution,
                              icon: const Icon(Icons.send),
                              label: Text(
                                isSaving
                                    ? 'Memproses...'
                                    : 'Distribusikan Stok',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Riwayat Distribusi',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (distributions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(25),
                      child: Center(
                        child: Text(
                          'Belum ada riwayat distribusi',
                        ),
                      ),
                    )
                  else
                    ...distributions.map(
                      (item) => buildDistributionCard(item),
                    ),
                ],
              ),
            ),
    );
  }
}
