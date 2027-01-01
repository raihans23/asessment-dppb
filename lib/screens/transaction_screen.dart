import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/transaction.dart';
import '../services/api_exception.dart';
import '../services/transaction_service.dart';
import '../utils/formatters.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import '../widgets/logout_button.dart';
import 'transaction_detail_screen.dart';

/// Halaman riwayat transaksi: `ListView.builder` + pull-to-refresh +
/// pagination, lalu tap untuk membuka halaman detail.
class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key, this.transactionService});

  final TransactionService? transactionService;

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  late final TransactionService _service =
      widget.transactionService ?? TransactionService();

  final ScrollController _scrollController = ScrollController();
  final List<Transaction> _transactions = [];

  int _page = 1;
  int _total = 0;
  bool _hasMore = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) {
      return;
    }

    final position = _scrollController.position;

    if (position.pixels >= position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadFirstPage() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _service.fetchTransactions(
        page: 1,
        limit: AppConfig.pageSize,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _transactions
          ..clear()
          ..addAll(result.items);
        _page = result.page;
        _total = result.total;
        _hasMore = result.hasMore;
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

  Future<void> _loadMore() async {
    if (_isLoading || _isLoadingMore || !_hasMore) {
      return;
    }

    setState(() => _isLoadingMore = true);

    try {
      final result = await _service.fetchTransactions(
        page: _page + 1,
        limit: AppConfig.pageSize,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _transactions.addAll(result.items);
        _page = result.page;
        _total = result.total;
        _hasMore = result.hasMore;
        _isLoadingMore = false;
      });
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat halaman berikutnya: ${error.message}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _openDetail(Transaction transaction) async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) =>
            TransactionDetailScreen(transactionId: transaction.id),
      ),
    );

    if (changed == true && mounted) {
      await _loadFirstPage();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Riwayat Transaksi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: const [LogoutButton()],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _transactions.isEmpty) {
      return const LoadingView(message: 'Memuat transaksi...');
    }

    if (_errorMessage != null && _transactions.isEmpty) {
      return ErrorView(
        title: 'Gagal memuat transaksi',
        message: _errorMessage!,
        onRetry: _loadFirstPage,
      );
    }

    if (_transactions.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadFirstPage,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 80),
            EmptyView(
              icon: Icons.receipt_long_outlined,
              title: 'Belum ada transaksi',
              subtitle:
                  'Transaksi yang dibuat lewat halaman Keranjang POS '
                  'akan muncul di sini.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFirstPage,
      child: ListView.builder(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: _transactions.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Total $_total transaksi tersimpan',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            );
          }

          if (index == _transactions.length + 1) {
            return _buildFooter();
          }

          final transaction = _transactions[index - 1];

          return _TransactionCard(
            transaction: transaction,
            onTap: () => _openDetail(transaction),
          );
        },
      ),
    );
  }

  Widget _buildFooter() {
    if (_isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }

    if (_hasMore) {
      return Center(
        child: TextButton(
          onPressed: _loadMore,
          child: const Text('Muat lebih banyak'),
        ),
      );
    }

    return const SizedBox(height: 8);
  }
}

/// Kartu satu transaksi.
class _TransactionCard extends StatelessWidget {
  const _TransactionCard({required this.transaction, required this.onTap});

  final Transaction transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final itemCount = transaction.items.fold<int>(
      0,
      (sum, item) => sum + item.quantity,
    );

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: Colors.deepPurple.shade50,
          child: const Icon(
            Icons.receipt_long,
            color: Colors.deepPurple,
            size: 20,
          ),
        ),
        title: Text(
          'Transaksi #${transaction.id}',
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${transaction.cashierName} • '
          '${Formatters.dateTime(transaction.transactionDate)}\n'
          '$itemCount item terjual',
          style: const TextStyle(fontSize: 12),
        ),
        isThreeLine: true,
        trailing: Text(
          Formatters.rupiah(transaction.total),
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
      ),
    );
  }
}
