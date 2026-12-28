
import 'package:flutter/material.dart';

import '../models/product.dart';
import '../services/product_service.dart';
import '../widgets/product_card.dart';

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key});

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {

  final ProductService service = ProductService();

  List<Product> products = [];

  bool isLoading = false;

  final TextEditingController nameController =
      TextEditingController();

  final TextEditingController skuController =
      TextEditingController();

  final TextEditingController descriptionController =
      TextEditingController();

  final TextEditingController priceController =
      TextEditingController();

  final TextEditingController stockController =
      TextEditingController();

  final TextEditingController minStockController =
      TextEditingController(text: '5');

  final TextEditingController searchController =
      TextEditingController();

  int? selectedCategory;

  @override
  void initState() {
    super.initState();
    loadProducts();
  }

  @override
  void dispose() {
    nameController.dispose();
    skuController.dispose();
    descriptionController.dispose();
    priceController.dispose();
    stockController.dispose();
    minStockController.dispose();
    searchController.dispose();
    super.dispose();
  }

  // GET DATA PRODUK
  Future<void> loadProducts({String search = ''}) async {
    setState(() {
      isLoading = true;
    });

    try {
      final result = await service.getProducts(search: search);

      if (!mounted) return;

      setState(() {
        products = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal memuat produk: $e')),
      );
    }
  }

  // RESET FORM
  void resetForm() {
    nameController.clear();
    skuController.clear();
    descriptionController.clear();
    priceController.clear();
    stockController.clear();
    minStockController.text = '5';
    selectedCategory = null;
  }

  // FORM TAMBAH DAN EDIT
  void showProductForm({Product? product}) {
    final bool isEdit = product != null;

    if (isEdit) {
      nameController.text = product.name;
      skuController.text = product.sku;
      descriptionController.text = product.description;
      priceController.text = product.price.toStringAsFixed(0);
      stockController.text = product.stock.toString();
      minStockController.text = product.minStock.toString();
      selectedCategory = product.categoryId;
    } else {
      resetForm();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),

              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEdit ? 'Edit Produk' : 'Tambah Produk',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 20),

                    buildField(nameController, 'Nama Produk'),

                    buildField(skuController, 'SKU'),

                    buildField(descriptionController, 'Deskripsi'),

                    buildField(
                      priceController,
                      'Harga',
                      number: true,
                    ),

                    buildField(
                      stockController,
                      'Stok',
                      number: true,
                    ),

                    buildField(
                      minStockController,
                      'Batas Minimum Stok',
                      number: true,
                    ),

                    const SizedBox(height: 10),

                    DropdownButtonFormField<int>(
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Kategori',
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 1,
                          child: Text('Pakaian'),
                        ),
                        DropdownMenuItem(
                          value: 2,
                          child: Text('Elektronik'),
                        ),
                        DropdownMenuItem(
                          value: 3,
                          child: Text('Aksesoris'),
                        ),
                        DropdownMenuItem(
                          value: 4,
                          child: Text('Peralatan'),
                        ),
                        DropdownMenuItem(
                          value: 5,
                          child: Text('Sepatu'),
                        ),
                      ],
                      onChanged: (value) {
                        setSheetState(() {
                          selectedCategory = value;
                        });
                      },
                    ),

                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () async {
                          if (nameController.text.trim().isEmpty ||
                              skuController.text.trim().isEmpty ||
                              priceController.text.trim().isEmpty ||
                              stockController.text.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Nama, SKU, harga, dan stok wajib diisi',
                                ),
                              ),
                            );
                            return;
                          }

                          final price = double.tryParse(
                            priceController.text,
                          );

                          final stock = int.tryParse(
                            stockController.text,
                          );

                          final minStock = int.tryParse(
                            minStockController.text,
                          );

                          if (price == null ||
                              price < 0 ||
                              stock == null ||
                              stock < 0 ||
                              minStock == null ||
                              minStock < 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Harga dan stok harus berupa angka valid',
                                ),
                              ),
                            );
                            return;
                          }

                          final newProduct = Product(
                            id: product?.id ?? 0,
                            categoryId: selectedCategory,
                            name: nameController.text.trim(),
                            sku: skuController.text.trim(),
                            description: descriptionController.text.trim(),
                            price: price,
                            stock: stock,
                            minStock: minStock,
                          );

                          try {
                            if (isEdit) {
                              await service.updateProduct(newProduct);
                            } else {
                              await service.addProduct(newProduct);
                            }

                            if (!mounted) return;

                            Navigator.pop(sheetContext);

                            resetForm();

                            await loadProducts();

                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isEdit
                                      ? 'Produk berhasil diperbarui'
                                      : 'Produk berhasil ditambahkan',
                                ),
                              ),
                            );
                          } catch (e) {
                            if (!mounted) return;

                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Gagal: $e'),
                              ),
                            );
                          }
                        },
                        child: Text(
                          isEdit ? 'Simpan Perubahan' : 'Tambah Produk',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget buildField(
    TextEditingController controller,
    String label, {
    bool number = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: controller,
        keyboardType: number
            ? const TextInputType.numberWithOptions(decimal: true)
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
        ),
      ),
    );
  }

  // DELETE PRODUK
  Future<void> deleteProduct(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus Produk?'),
          content: const Text(
            'Apakah kamu yakin ingin menghapus produk ini?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await service.deleteProduct(id);

      if (!mounted) return;

      await loadProducts();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk berhasil dihapus'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menghapus produk: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Manajemen Produk',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showProductForm(),
        icon: const Icon(Icons.add),
        label: const Text('Tambah Produk'),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),

        child: Column(
          children: [
            TextField(
              controller: searchController,
              onChanged: (value) {
                loadProducts(search: value);
              },
              decoration: InputDecoration(
                hintText: 'Cari nama produk atau SKU...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  onPressed: () {
                    searchController.clear();
                    loadProducts();
                  },
                  icon: const Icon(Icons.close),
                ),
              ),
            ),

            const SizedBox(height: 16),

            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : products.isEmpty
                      ? const Center(
                          child: Text('Produk tidak ditemukan'),
                        )
                      : RefreshIndicator(
                          onRefresh: () => loadProducts(
                            search: searchController.text,
                          ),

                          child: ListView.builder(
                            itemCount: products.length,

                            itemBuilder: (context, index) {
                              final product = products[index];

                              return ProductCard(
                                product: product,

                                onEdit: () {
                                  showProductForm(product: product);
                                },

                                onDelete: () {
                                  deleteProduct(product.id);
                                },
                              );
                            },
                          ),
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
