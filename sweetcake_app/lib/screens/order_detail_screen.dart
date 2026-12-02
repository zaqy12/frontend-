import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/order_model.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import '../services/api_client.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import '../widgets/form_widgets.dart';
import '../widgets/product_card.dart';

const Map<String, List<String>> _allowedTransitions = {
  'pending': ['paid', 'processing', 'cancelled'],
  'paid': ['processing', 'cancelled'],
  'processing': ['shipped', 'cancelled'],
  'shipped': ['completed'],
  'completed': [],
  'cancelled': [],
};

const Map<String, String> _statusHelp = {
  'pending': 'Pesanan masuk, menunggu konfirmasi.',
  'paid': 'Pembayaran diterima.',
  'processing': 'Pesanan sedang disiapkan di dapur.',
  'shipped': 'Pesanan dalam perjalanan.',
  'completed': 'Pesanan selesai.',
  'cancelled': 'Pesanan dibatalkan, stok dikembalikan.',
};

/// Detail pesanan: item, total, status, dan aksi admin.
class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, required this.orderId});

  final int orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  OrderModel? _order;
  String? _error;
  bool _loading = true;
  bool _updating = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final order = await context.read<OrderProvider>().fetchDetail(widget.orderId);
      if (!mounted) return;
      setState(() => _order = order);
    } on ApiException catch (err) {
      if (!mounted) return;
      setState(() => _error = err.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _changeStatus(String status) async {
    final order = _order;
    if (order == null) return;

    final confirmed = await confirmDialog(
      context,
      title: 'Ubah status pesanan?',
      message: 'Status pesanan #${order.id} akan diubah menjadi "${orderStatusLabel(status)}".',
      confirmLabel: 'Ubah status',
      destructive: status == 'cancelled',
    );
    if (!confirmed || !mounted) return;

    setState(() => _updating = true);
    try {
      final updated = await context.read<OrderProvider>().updateStatus(order.id, status);
      if (!mounted) return;
      setState(() => _order = updated);
      AppSnack.success(context, 'Status diubah menjadi ${orderStatusLabel(status)}');
    } on ApiException catch (err) {
      if (!mounted) return;
      AppSnack.error(context, err.message);
    } finally {
      if (mounted) setState(() => _updating = false);
    }
  }

  Future<void> _delete() async {
    final order = _order;
    if (order == null) return;
    final confirmed = await confirmDialog(
      context,
      title: 'Hapus pesanan?',
      message:
          'Pesanan #${order.id} akan dihapus permanen dan stok produk dikembalikan.',
    );
    if (!confirmed || !mounted) return;

    try {
      await context.read<OrderProvider>().deleteOrder(order.id);
      if (!mounted) return;
      AppSnack.success(context, 'Pesanan berhasil dihapus');
      Navigator.of(context).pop();
    } on ApiException catch (err) {
      if (!mounted) return;
      AppSnack.error(context, err.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    return Scaffold(
      appBar: AppBar(
        title: Text('Pesanan #${widget.orderId}'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: _load,
            icon: const Icon(Icons.refresh, size: 20),
          ),
          if (_order != null && _canDelete(_order!, isAdmin))
            IconButton(
              tooltip: 'Hapus pesanan',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.danger),
            ),
        ],
      ),
      body: _body(isAdmin),
    );
  }

  bool _canDelete(OrderModel order, bool isAdmin) {
    // Admin bebas menghapus; pelanggan hanya pesanan pending miliknya.
    return isAdmin || order.status == 'pending';
  }

  Widget _body(bool isAdmin) {
    if (_loading && _order == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null && _order == null) {
      return ErrorState(message: _error!, onRetry: _load);
    }
    final order = _order!;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusChip(status: order.status),
                    const Spacer(),
                    Text(
                      formatDateTime(order.createdAt),
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  _statusHelp[order.status] ?? '',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(),
                const SizedBox(height: AppSpacing.md),
                _infoRow(Icons.person_outline, 'Pelanggan', order.customerName ?? '-'),
                if (order.customerEmail != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _infoRow(Icons.mail_outline, 'Email', order.customerEmail!),
                ],
                if (order.notes != null && order.notes!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.sm),
                  _infoRow(Icons.sticky_note_2_outlined, 'Catatan', order.notes!),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          const SectionHeader(title: 'Rincian produk'),
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                ...order.items.map(
                  (item) => ProductRow(
                    name: item.productName,
                    price: item.subtotal,
                    subtitle:
                        '${formatRupiahCompact(item.price)} × ${item.quantity}',
                    imageUrl: item.imageUrl,
                  ),
                ),
                const Divider(height: AppSpacing.lg),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                  child: Row(
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      Text(
                        formatRupiah(order.totalPrice),
                        style: AppTheme.heading(size: 19, weight: FontWeight.w700)
                            .copyWith(color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (isAdmin) ...[
            const SizedBox(height: AppSpacing.xl),
            const SectionHeader(
              title: 'Kelola status',
              subtitle: 'Ubah status sesuai progres pesanan',
            ),
            const SizedBox(height: AppSpacing.md),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final status in _allowedTransitions[order.status] ?? const <String>[])
                  ActionChip(
                    avatar: Icon(
                      status == 'cancelled' ? Icons.close : Icons.arrow_forward,
                      size: 15,
                      color: status == 'cancelled' ? AppColors.danger : AppColors.primary,
                    ),
                    label: Text(orderStatusLabel(status)),
                    onPressed: _updating ? null : () => _changeStatus(status),
                  ),
                if ((_allowedTransitions[order.status] ?? const []).isEmpty)
                  Text(
                    'Pesanan sudah final, tidak ada perubahan status lagi.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
            if (_updating) ...[
              const SizedBox(height: AppSpacing.md),
              const LinearProgressIndicator(),
            ],
          ],
          const SizedBox(height: AppSpacing.xxl),
        ],
      ),
    );
  }

  Widget _infoRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          width: 76,
          child: Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.textMuted),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}
