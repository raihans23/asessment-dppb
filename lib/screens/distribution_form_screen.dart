import 'package:material_ui/material_ui.dart';

import '../models/api_options.dart';
import '../models/distribution.dart';
import '../models/product.dart';
import '../models/user.dart';
import '../services/api_exception.dart';
import '../services/distribution_service.dart';
import '../services/option_service.dart';
import '../utils/validators.dart';

/// Form tambah / ubah distribusi stok.
///
/// [distribution] null = tambah (POST), tidak null = ubah (PUT).
class DistributionFormScreen extends StatefulWidget {
  const DistributionFormScreen({
    super.key,
    this.distribution,
    this.distributionService,
    this.optionService,
  });

  final Distribution? distribution;
  final DistributionService? distributionService;
  final OptionService? optionService;

  @override
  State<DistributionFormScreen> createState() => _DistributionFormScreenState();
}

class _DistributionFormScreenState extends State<DistributionFormScreen> {
  late final DistributionService _service =
      widget.distributionService ?? DistributionService();
  late final OptionService _optionService =
      widget.optionService ?? OptionService();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _quantityController;
  late final TextEditingController _noteController;

  ApiOptions? _options;
  bool _isLoadingOptions = true;
  String? _optionsError;
  bool _isSaving = false;

  int? _managerId;
  int? _cashierId;
  int? _productId;

  bool get _isEdit => widget.distribution != null;

  @override
  void initState() {
    super.initState();

    _quantityController = TextEditingController(
      text: widget.distribution?.quantity.toString() ?? '',
    );
    _noteController = TextEditingController(
      text: widget.distribution?.note ?? '',
    );
    _managerId = widget.distribution?.managerId;
    _cashierId = widget.distribution?.cashierId;
    _productId = widget.distribution?.productId;

    _loadOptions();

    if (_isEdit) {
      _loadDetail();
    }
  }

  /// Ambil data terbaru distribusi lewat `GET /distributions.php?id=`.
  Future<void> _loadDetail() async {
    final current = widget.distribution;

    if (current == null) {
      return;
    }

    try {
      final fresh = await _service.fetchDistribution(current.id);

      if (!mounted) {
        return;
      }

      setState(() {
        _managerId = fresh.managerId;
        _cashierId = fresh.cashierId;
        _productId = fresh.productId;
        _quantityController.text = fresh.quantity.toString();
        _noteController.text = fresh.note;
      });
    } on ApiException {
      // Gagal memuat detail: tetap pakai data yang dikirim dari halaman daftar.
    }
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _noteController.dispose();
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

        // Pilih otomatis opsi pertama jika belum ada pilihan (mode tambah).
        if (_managerId == null && options.managers.isNotEmpty) {
          _managerId = options.managers.first.id;
        }

        if (_cashierId == null && options.cashiers.isNotEmpty) {
          _cashierId = options.cashiers.first.id;
        }

        if (_productId == null) {
          final available = options.products.where(
            (product) => product.stock > 0,
          );

          if (available.isNotEmpty) {
            _productId = available.first.id;
          }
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

  Product? get _selectedProduct {
    final products = _options?.products ?? const <Product>[];

    for (final product in products) {
      if (product.id == _productId) {
        return product;
      }
    }

    return null;
  }

  /// Stok yang bisa didistribusikan: stok gudang + jumlah lama (saat ubah).
  int _availableStock(Product product) {
    final current = widget.distribution;
    final extra = current != null && current.productId == product.id
        ? current.quantity
        : 0;

    return product.stock + extra;
  }

  String? _validateQuantity(String? value) {
    final base = Validators.positiveInteger(value, label: 'Jumlah stok');

    if (base != null) {
      return base;
    }

    final product = _selectedProduct;

    if (product != null) {
      final quantity = int.parse(value!.trim());

      if (quantity > _availableStock(product)) {
        return 'Stok tersedia hanya ${_availableStock(product)}';
      }
    }

    return null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    if (_managerId == null || _cashierId == null || _productId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Manager, kasir, dan produk wajib dipilih'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final distribution = Distribution(
      id: widget.distribution?.id ?? 0,
      managerId: _managerId!,
      cashierId: _cashierId!,
      productId: _productId!,
      quantity: int.parse(_quantityController.text.trim()),
      note: _noteController.text.trim(),
    );

    try {
      if (_isEdit) {
        await _service.updateDistribution(distribution);
      } else {
        await _service.createDistribution(distribution);
      }

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdit
                ? 'Distribusi berhasil diperbarui'
                : 'Distribusi stok berhasil disimpan',
          ),
        ),
      );
      Navigator.pop(context, true);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan distribusi: ${error.message}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdit ? 'Ubah Distribusi' : 'Tambah Distribusi'),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoadingOptions) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_optionsError != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                size: 48,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 12),
              Text(
                'Gagal memuat data referensi: $_optionsError',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadOptions,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    final options = _options!;
    final selectedProduct = _selectedProduct;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildDropdown<User>(
                  label: 'Manager',
                  icon: Icons.person_outline,
                  value: _managerId,
                  items: options.managers,
                  idOf: (user) => user.id,
                  labelOf: (user) => user.name,
                  onChanged: (value) => setState(() => _managerId = value),
                  emptyMessage: 'Pilih manager',
                ),
                const SizedBox(height: 14),
                _buildDropdown<User>(
                  label: 'Kasir Penerima',
                  icon: Icons.point_of_sale_outlined,
                  value: _cashierId,
                  items: options.cashiers,
                  idOf: (user) => user.id,
                  labelOf: (user) => user.name,
                  onChanged: (value) => setState(() => _cashierId = value),
                  emptyMessage: 'Pilih kasir',
                ),
                const SizedBox(height: 14),
                _buildDropdown<Product>(
                  label: 'Produk',
                  icon: Icons.inventory_2_outlined,
                  value: _productId,
                  items: options.products,
                  idOf: (product) => product.id,
                  labelOf: (product) =>
                      '${product.name} (stok ${product.stock})',
                  onChanged: (value) {
                    setState(() => _productId = value);
                    _formKey.currentState?.validate();
                  },
                  emptyMessage: 'Pilih produk',
                ),
                if (selectedProduct != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warehouse_outlined,
                          size: 18,
                          color: Colors.green,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Stok gudang tersedia: '
                            '${_availableStock(selectedProduct)} unit',
                            style: const TextStyle(
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                TextFormField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Jumlah Stok',
                    prefixIcon: Icon(Icons.numbers),
                  ),
                  validator: _validateQuantity,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _noteController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (opsional)',
                    prefixIcon: Icon(Icons.notes),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _save,
                    icon: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send),
                    label: Text(
                      _isSaving
                          ? 'Menyimpan...'
                          : (_isEdit
                                ? 'Simpan Perubahan'
                                : 'Distribusikan Stok'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDropdown<T>({
    required String label,
    required IconData icon,
    required int? value,
    required List<T> items,
    required int Function(T item) idOf,
    required String Function(T item) labelOf,
    required ValueChanged<int?> onChanged,
    required String emptyMessage,
  }) {
    final hasValue = items.any((item) => idOf(item) == value);

    return DropdownButtonFormField<int>(
      initialValue: hasValue ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
      items: items
          .map(
            (item) => DropdownMenuItem<int>(
              value: idOf(item),
              child: Text(labelOf(item), overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: onChanged,
      validator: (selected) => selected == null ? emptyMessage : null,
    );
  }
}
