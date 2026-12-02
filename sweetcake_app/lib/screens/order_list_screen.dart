import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/order_model.dart';
import '../providers/auth_provider.dart';
import '../providers/order_provider.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import '../widgets/form_widgets.dart';

const List<({String? value, String label})> _statusFilters = [
  (value: null, label: 'Semua'),
  (value: 'pending', label: 'Menunggu'),
  (value: 'processing', label: 'Diproses'),
  (value: 'shipped', label: 'Dikirim'),
  (value: 'completed', label: 'Selesai'),
  (value: 'cancelled', label: 'Dibatalkan'),
];

/// Daftar pesanan. Admin melihat semua pesanan; pelanggan hanya miliknya.
class OrderListScreen extends StatefulWidget {
  const OrderListScreen({super.key});

  @override
  State<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends State<OrderListScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<OrderProvider>().load();
    });
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      context.read<OrderProvider>().loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final orders = context.watch<OrderProvider>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: isAdmin ? 'Kelola Pesanan' : 'Pesanan Saya',
              subtitle: isAdmin
                  ? 'Pantau dan ubah status pesanan pelanggan'
                  : 'Riwayat dan status pesanan Anda',
              trailing: IconButton(
                tooltip: 'Muat ulang',
                onPressed: () => orders.load(refresh: true),
                icon: const Icon(Icons.refresh, size: 20),
              ),
            ),
            SizedBox(
              height: 56,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                itemCount: _statusFilters.length,
                separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.sm),
                itemBuilder: (context, index) {
                  final filter = _statusFilters[index];
                  return ChoiceChip(
                    label: Text(filter.label),
                    selected: orders.statusFilter == filter.value,
                    onSelected: (_) {
                      orders.setStatusFilter(filter.value);
                      orders.load();
                    },
                  );
                },
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => orders.load(refresh: true),
                child: _body(orders, isAdmin),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(OrderProvider orders, bool isAdmin) {
    if (orders.loading && orders.items.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: 4,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (_, __) => Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox(height: 14, width: 120),
              SizedBox(height: 10),
              SkeletonBox(height: 12, width: 180),
              SizedBox(height: 10),
              SkeletonBox(height: 12, width: 90),
            ],
          ),
        ),
      );
    }

    if (orders.error != null && orders.items.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 60),
          ErrorState(message: orders.error!, onRetry: () => orders.load(refresh: true)),
        ],
      );
    }

    if (orders.items.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 40),
          EmptyState(
            icon: Icons.receipt_long_outlined,
            title: orders.statusFilter == null ? 'Belum ada pesanan' : 'Tidak ada pesanan',
            message: orders.statusFilter == null
                ? (isAdmin
                    ? 'Pesanan dari pelanggan akan muncul di sini.'
                    : 'Belum ada pesanan. Mulai dari katalog dan buat pesanan pertama Anda.')
                : 'Tidak ada pesanan dengan status ini. Coba filter lain.',
          ),
        ],
      );
    }

    return ListView.separated(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xxl),
      itemCount: orders.items.length + (orders.loadingMore ? 1 : 0),
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        if (index >= orders.items.length) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        return _OrderCard(order: orders.items[index], isAdmin: isAdmin);
      },
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.isAdmin});

  final OrderModel order;
  final bool isAdmin;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => Navigator.of(context).pushNamed('/order-detail', arguments: order.id),
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Pesanan #${order.id}',
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  StatusChip(status: order.status, dense: true),
                ],
              ),
              const SizedBox(height: 6),
              if (isAdmin && order.customerName != null)
                Text(
                  order.customerName!,
                  style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                ),
              Text(
                '${formatDateTime(order.createdAt)} · ${order.itemCount ?? 0} item',
                style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Text(
                    formatRupiah(order.totalPrice),
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const Spacer(),
                  const Text(
                    'Lihat detail',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  const Icon(Icons.chevron_right, size: 16, color: AppColors.textMuted),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
