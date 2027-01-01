import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../services/api_exception.dart';
import '../services/transaction_service.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';

/// Form ubah transaksi (PUT /transactions.php?id=): mengubah uang
/// pembayaran dan catatan. Kembalian dihitung ulang oleh server.
class TransactionFormScreen extends StatefulWidget {
  const TransactionFormScreen({
    super.key,
    required this.transaction,
    this.transactionService,
  });

  final Transaction transaction;
  final TransactionService? transactionService;

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  late final TransactionService _service =
      widget.transactionService ?? TransactionService();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _paymentController;
  late final TextEditingController _noteController;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _paymentController = TextEditingController(
      text: widget.transaction.payment.toStringAsFixed(0),
    );
    _noteController = TextEditingController(text: widget.transaction.note);
  }

  @override
  void dispose() {
    _paymentController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String? _validatePayment(String? value) {
    final base = Validators.nonNegativeNumber(value, label: 'Uang pembayaran');

    if (base != null) {
      return base;
    }

    final payment = double.parse(value!.trim());

    if (payment < widget.transaction.total) {
      return 'Pembayaran tidak boleh kurang dari '
          '${Formatters.rupiah(widget.transaction.total)}';
    }

    return null;
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      final updated = await _service.updateTransaction(
        widget.transaction.id,
        payment: double.parse(_paymentController.text.trim()),
        note: _noteController.text.trim(),
      );

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Transaksi berhasil diperbarui')),
      );
      Navigator.pop(context, updated);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui transaksi: ${error.message}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final transaction = widget.transaction;

    return Scaffold(
      appBar: AppBar(title: Text('Ubah Transaksi #${transaction.id}')),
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
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Kasir: ${transaction.cashierName}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tanggal: '
                              '${Formatters.dateTime(transaction.transactionDate)}',
                              style: const TextStyle(color: Colors.grey),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Total belanja: ${Formatters.rupiah(transaction.total)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _paymentController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Uang Pembayaran',
                        prefixText: 'Rp ',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      validator: _validatePayment,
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
                            : const Text('Simpan Perubahan'),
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
}
