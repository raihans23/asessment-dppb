import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../services/api_exception.dart';
import '../services/transaction_service.dart';
import '../utils/formatters.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import 'transaction_form_screen.dart';

/// Halaman detail transaksi: mengambil data lewat `GET /transactions.php?id=`
/// lalu menampilkan item, total, pembayaran, dan kembalian.
class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
    this.transactionService,
  });

  final int transactionId;
  final TransactionService? transactionService;

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  late final TransactionService _service =
      widget.transactionService ?? TransactionService();

  Transaction? _transaction;
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _errorMessage;
  bool _changed = false;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final transaction = await _service.fetchTransaction(widget.transactionId);

      if (!mounted) {
        return;
      }

      setState(() {
        _transaction = transaction;
        _isLoading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = error.message;
        _isLoading = false;
      });
    }
  }

  Future<void> _editTransaction() async {
    final transaction = _transaction;

    if (transaction == null) {
      return;
    }

    final updated = await Navigator.push<Transaction>(
      context,
      MaterialPageRoute<Transaction>(
        builder: (context) => TransactionFormScreen(transaction: transaction),
      ),
    );

    if (updated != null && mounted) {
      setState(() {
        _transaction = updated;
        _changed = true;
      });
    }
  }

  Future<void> _deleteTransaction() async {
    final transaction = _transaction;

    if (transaction == null) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus transaksi?'),
          content: Text(
            'Transaksi #${transaction.id} akan dihapus dan stok barang '
            'dikembalikan ke kasir ${transaction.cashierName}.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) {
      return;
    }

    setState(() => _isDeleting = true);

    try {
      await _service.deleteTransaction(transaction.id);

      messenger.showSnackBar(
        SnackBar(
          content: Text('Transaksi #${transaction.id} berhasil dihapus'),
        ),
      );
      navigator.pop(true);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _isDeleting = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus transaksi: ${error.message}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }

        Navigator.pop(context, _changed);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text('Transaksi #${widget.transactionId}'),
          actions: [
            IconButton(
              tooltip: 'Ubah pembayaran',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _transaction == null || _isDeleting
                  ? null
                  : _editTransaction,
            ),
            IconButton(
              tooltip: 'Hapus transaksi',
              icon: const Icon(Icons.delete_outline),
              onPressed: _transaction == null || _isDeleting
                  ? null
                  : _deleteTransaction,
            ),
          ],
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _transaction == null) {
      return const LoadingView(message: 'Memuat detail transaksi...');
    }

    if (_errorMessage != null && _transaction == null) {
      return ErrorView(
        title: 'Gagal memuat transaksi',
        message: _errorMessage!,
        onRetry: _loadDetail,
      );
    }

    final transaction = _transaction!;

    return RefreshIndicator(
      onRefresh: _loadDetail,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Color(0xFFEDEBFF),
                        child: Icon(
                          Icons.receipt_long,
                          color: Colors.deepPurple,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Transaksi #${transaction.id}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Kasir: ${transaction.cashierName}',
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Icon(
                        Icons.event_outlined,
                        size: 16,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        Formatters.dateTime(transaction.transactionDate),
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                  if (transaction.note.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.notes, size: 16, color: Colors.grey),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            transaction.note,
                            style: const TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Item Terjual',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: transaction.items.isEmpty
                  ? const [ListTile(title: Text('Tidak ada detail item'))]
                  : transaction.items.map((item) {
                      return ListTile(
                        dense: true,
                        title: Text(item.productName),
                        subtitle: Text(
                          '${item.quantity} × ${Formatters.rupiah(item.price)}',
                        ),
                        trailing: Text(
                          Formatters.rupiah(item.subtotal),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      );
                    }).toList(),
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'Ringkasan Pembayaran',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _SummaryRow(
                    label: 'Total Belanja',
                    value: Formatters.rupiah(transaction.total),
                    bold: true,
                  ),
                  const Divider(height: 22),
                  _SummaryRow(
                    label: 'Pembayaran',
                    value: Formatters.rupiah(transaction.payment),
                  ),
                  const SizedBox(height: 8),
                  _SummaryRow(
                    label: 'Kembalian',
                    value: Formatters.rupiah(transaction.changeAmount),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isDeleting ? null : _deleteTransaction,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Hapus'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _isDeleting ? null : _editTransaction,
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Ubah Pembayaran'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Baris label + nilai pada ringkasan pembayaran.
class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Text(
          value,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.w600,
            fontSize: bold ? 16 : 14,
          ),
        ),
      ],
    );
  }
}
