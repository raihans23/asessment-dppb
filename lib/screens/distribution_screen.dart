import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../models/distribution.dart';
import '../services/api_exception.dart';
import '../services/distribution_service.dart';
import '../utils/formatters.dart';
import '../widgets/empty_view.dart';
import '../widgets/error_view.dart';
import '../widgets/loading_view.dart';
import '../widgets/logout_button.dart';
import 'distribution_form_screen.dart';

/// Halaman distribusi stok: `ListView.separated` + pull-to-refresh +
/// pagination (infinite scroll) + tambah/ubah/hapus.
class DistributionScreen extends StatefulWidget {
  const DistributionScreen({super.key, this.distributionService});

  final DistributionService? distributionService;

  @override
  State<DistributionScreen> createState() => _DistributionScreenState();
}

class _DistributionScreenState extends State<DistributionScreen> {
  late final DistributionService _service =
      widget.distributionService ?? DistributionService();

  final ScrollController _scrollController = ScrollController();
  final List<Distribution> _distributions = [];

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
      final result = await _service.fetchDistributions(
        page: 1,
        limit: AppConfig.pageSize,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _distributions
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
      final result = await _service.fetchDistributions(
        page: _page + 1,
        limit: AppConfig.pageSize,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _distributions.addAll(result.items);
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

  Future<void> _openForm({Distribution? distribution}) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (context) =>
            DistributionFormScreen(distribution: distribution),
      ),
    );

    if (saved == true && mounted) {
      await _loadFirstPage();
    }
  }

  Future<void> _deleteDistribution(Distribution distribution) async {
    final messenger = ScaffoldMessenger.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus distribusi?'),
          content: Text(
            'Distribusi ${distribution.quantity} unit '
            '"${distribution.productName}" ke ${distribution.cashierName} '
            'akan dibatalkan dan stok dikembalikan ke gudang.',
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

    try {
      await _service.deleteDistribution(distribution.id);

      if (!mounted) {
        return;
      }

      messenger.showSnackBar(
        const SnackBar(content: Text('Distribusi berhasil dihapus')),
      );
      await _loadFirstPage();
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }

      messenger.showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus distribusi: ${error.message}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Distribusi Stok',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: const [LogoutButton()],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Distribusi'),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading && _distributions.isEmpty) {
      return const LoadingView(message: 'Memuat distribusi...');
    }

    if (_errorMessage != null && _distributions.isEmpty) {
      return ErrorView(
        title: 'Gagal memuat distribusi',
        message: _errorMessage!,
        onRetry: _loadFirstPage,
      );
    }

    if (_distributions.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadFirstPage,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 80),
            EmptyView(
              icon: Icons.local_shipping_outlined,
              title: 'Belum ada distribusi stok',
              subtitle:
                  'Tekan tombol Distribusi untuk mencatat pengiriman '
                  'stok dari manager ke kasir.',
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadFirstPage,
      child: ListView.separated(
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        itemCount: _distributions.length + 1,
        separatorBuilder: (context, index) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (index == _distributions.length) {
            return _buildFooter();
          }

          final distribution = _distributions[index];

          return _DistributionTile(
            distribution: distribution,
            onTap: () => _openForm(distribution: distribution),
            onEdit: () => _openForm(distribution: distribution),
            onDelete: () => _deleteDistribution(distribution),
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

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Center(
        child: Text(
          'Semua $_total distribusi sudah ditampilkan',
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
      ),
    );
  }
}

/// Kartu satu baris distribusi.
class _DistributionTile extends StatelessWidget {
  const _DistributionTile({
    required this.distribution,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final Distribution distribution;
  final VoidCallback onTap;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: Colors.deepPurple.shade50,
          child: const Icon(
            Icons.local_shipping_outlined,
            color: Colors.deepPurple,
            size: 20,
          ),
        ),
        title: Text(
          distribution.productName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 2),
            Text(
              '${distribution.sku} • kasir ${distribution.cashierName}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12),
            ),
            Text(
              '${distribution.managerName} • '
              '${Formatters.dateTime(distribution.distributionDate)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '+${distribution.quantity}',
              style: const TextStyle(
                color: Colors.green,
                fontWeight: FontWeight.bold,
              ),
            ),
            IconButton(
              tooltip: 'Aksi',
              icon: const Icon(Icons.more_vert),
              onPressed: () => _showActions(context),
            ),
          ],
        ),
      ),
    );
  }

  /// Aksi ubah/hapus dalam bottom sheet (showModalBottomSheet).
  void _showActions(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Ubah distribusi'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onEdit();
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text(
                  'Hapus distribusi',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  onDelete();
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
