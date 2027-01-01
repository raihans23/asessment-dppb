import 'package:material_ui/material_ui.dart';

import '../models/api_options.dart';
import '../models/product.dart';
import '../services/api_exception.dart';
import '../services/option_service.dart';
import '../services/product_service.dart';
import '../utils/validators.dart';

/// Form tambah / ubah produk dengan validasi `TextFormField.validator`.
///
/// Jika [product] null berarti mode tambah (POST), jika tidak berarti
/// mode ubah (PUT). Mengembalikan [Product] hasil simpan lewat `Navigator.pop`.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({
    super.key,
    this.product,
    this.productService,
    this.optionService,
  });

  final Product? product;
  final ProductService? productService;
  final OptionService? optionService;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  late final ProductService _productService =
      widget.productService ?? ProductService();
  late final OptionService _optionService =
      widget.optionService ?? OptionService();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _skuController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _priceController;
  late final TextEditingController _stockController;
  late final TextEditingController _minStockController;
  late final TextEditingController _imageUrlController;

  int? _categoryId;
  ApiOptions? _options;
  bool _isLoadingOptions = true;
  String? _optionsError;
  bool _isSaving = false;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();

    final product = widget.product;

    _nameController = TextEditingController(text: product?.name ?? '');
    _skuController = TextEditingController(text: product?.sku ?? '');
    _descriptionController = TextEditingController(
      text: product?.description ?? '',
    );
    _priceController = TextEditingController(
      text: product == null ? '' : product.price.toStringAsFixed(0),
    );
    _stockController = TextEditingController(
      text: product?.stock.toString() ?? '',
    );
    _minStockController = TextEditingController(
      text: product?.minStock.toString() ?? '5',
    );
    _imageUrlController = TextEditingController(text: product?.imageUrl ?? '');
    _categoryId = product?.categoryId;

    _loadOptions();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _minStockController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  Future<void> _loadOptions() async {
    setState(() {
      _isLoadingOptions = true;
      _optionsError = null;
    });

    try {
      final options = await _optionService.fetchOptions();

      if (!mounted) {
        return;
      }

      setState(() {
        _options = options;
        _isLoadingOptions = false;

        if (_categoryId != null &&
            !options.categories.any((category) => category.id == _categoryId)) {
          _categoryId = null;
        }
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _optionsError = error.message;
        _isLoadingOptions = false;
      });
    }
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSaving = true);

    final imageUrl = _imageUrlController.text.trim();

    final product = Product(
      id: widget.product?.id ?? 0,
      categoryId: _categoryId,
      name: _nameController.text.trim(),
      sku: _skuController.text.trim(),
      description: _descriptionController.text.trim(),
      price: double.parse(_priceController.text.trim()),
      stock: int.parse(_stockController.text.trim()),
      minStock: int.parse(_minStockController.text.trim()),
      imageUrl: imageUrl.isEmpty ? null : imageUrl,
    );

    try {
      final saved = _isEdit
          ? await _productService.updateProduct(product)
          : await _productService.createProduct(product);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Produk berhasil diperbarui'
                : 'Produk berhasil ditambahkan',
          ),
        ),
      );
      Navigator.pop(context, saved);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan produk: ${error.message}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Ubah Produk' : 'Tambah Produk')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Nama Produk',
                        prefixIcon: Icon(Icons.inventory_2_outlined),
                      ),
                      validator: (value) => Validators.minLength(
                        value,
                        min: 3,
                        label: 'Nama produk',
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _skuController,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'SKU',
                        prefixIcon: Icon(Icons.qr_code_2_outlined),
                      ),
                      validator: (value) =>
                          Validators.minLength(value, min: 3, label: 'SKU'),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Deskripsi (opsional)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _priceController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Harga',
                              prefixText: 'Rp ',
                            ),
                            validator: (value) => Validators.nonNegativeNumber(
                              value,
                              label: 'Harga',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _stockController,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Stok',
                            ),
                            validator: (value) => Validators.nonNegativeInteger(
                              value,
                              label: 'Stok',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _minStockController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Batas Minimum Stok',
                      ),
                      validator: (value) => Validators.nonNegativeInteger(
                        value,
                        label: 'Batas minimum stok',
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildCategoryField(),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _imageUrlController,
                      keyboardType: TextInputType.url,
                      decoration: const InputDecoration(
                        labelText: 'URL Gambar (opsional)',
                        hintText: 'https://contoh.com/gambar.jpg',
                        prefixIcon: Icon(Icons.image_outlined),
                      ),
                      validator: (value) =>
                          Validators.optionalUrl(value, label: 'URL gambar'),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _save,
                        child: _isSaving
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _isEdit ? 'Simpan Perubahan' : 'Tambah Produk',
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryField() {
    if (_isLoadingOptions) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: LinearProgressIndicator(minHeight: 2),
      );
    }

    if (_optionsError != null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              'Gagal memuat kategori: $_optionsError',
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
          TextButton(onPressed: _loadOptions, child: const Text('Coba Lagi')),
        ],
      );
    }

    final categories = _options?.categories ?? const [];

    return DropdownButtonFormField<int>(
      initialValue: _categoryId,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Kategori',
        prefixIcon: Icon(Icons.category_outlined),
      ),
      items: [
        const DropdownMenuItem<int>(value: null, child: Text('Tanpa kategori')),
        ...categories.map(
          (category) => DropdownMenuItem<int>(
            value: category.id,
            child: Text(category.name),
          ),
        ),
      ],
      onChanged: (value) => setState(() => _categoryId = value),
    );
  }
}
