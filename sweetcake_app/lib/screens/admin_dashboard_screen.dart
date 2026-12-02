import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/dashboard_model.dart';
import '../providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import '../widgets/form_widgets.dart';
import '../widgets/product_card.dart';
import 'order_detail_screen.dart';

/// Dashboard admin: statistik toko, grafik penjualan 7 hari, stok menipis,
/// produk terbaru, dan pesanan terakhir.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().loadAdmin();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final dash = context.watch<DashboardProvider>();
    final data = dash.adminData;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => context.read<DashboardProvider>().loadAdmin(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, AppSpacing.xxl),
            children: [
              PageHeader(
                title: 'Dashboard',
                subtitle: 'Halo, ${auth.user?.name.split(' ').first ?? 'Admin'} · ringkasan toko hari ini',
                padding: EdgeInsets.zero,
                trailing: IconButton(
                  tooltip: 'Muat ulang',
                  onPressed: () => context.read<DashboardProvider>().loadAdmin(),
                  icon: const Icon(Icons.refresh, size: 20),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (dash.loading && data == null)
                const _DashboardSkeleton()
              else if (dash.error != null && data == null)
                ErrorState(
                  message: dash.error!,
                  onRetry: () => context.read<DashboardProvider>().loadAdmin(),
                )
              else if (data != null) ...[
                _statGrid(data),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(
                  title: 'Penjualan 7 hari',
                  subtitle: 'Total pesanan dan omzet per hari',
                ),
                const SizedBox(height: AppSpacing.md),
                _SalesChart(points: data.salesChart),
                const SizedBox(height: AppSpacing.xl),
                _statusBreakdown(data.ordersByStatus),
                const SizedBox(height: AppSpacing.xl),
                SectionHeader(
                  title: 'Stok menipis',
                  subtitle: data.lowStockProducts.isEmpty
                      ? 'Semua stok aman'
                      : '${data.lowStockProducts.length} produk perlu restock',
                ),
                const SizedBox(height: AppSpacing.md),
                _lowStock(data.lowStockProducts),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Paling banyak terjual'),
                const SizedBox(height: AppSpacing.md),
                _bestSellers(data.bestSellers),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(
                  title: 'Pesanan terbaru',
                  subtitle: 'Ketuk pesanan untuk melihat detail dan mengubah status',
                ),
                const SizedBox(height: AppSpacing.sm),
                _recentOrders(context, data.recentOrders),
                const SizedBox(height: AppSpacing.xl),
                const SectionHeader(title: 'Produk terbaru'),
                const SizedBox(height: AppSpacing.md),
                _latestProducts(context, data.latestProducts),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _statGrid(AdminDashboardModel data) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: AppSpacing.md,
      crossAxisSpacing: AppSpacing.md,
      childAspectRatio: 1.55,
      children: [
        StatTile(
          label: 'Total produk',
          value: '${data.totalProducts}',
          icon: Icons.inventory_2_outlined,
        ),
        StatTile(
          label: 'Kategori',
          value: '${data.totalCategories}',
          icon: Icons.category_outlined,
          tint: AppColors.statusPaidBg,
          iconColor: AppColors.statusPaid,
        ),
        StatTile(
          label: 'Total pesanan',
          value: '${data.totalOrders}',
          icon: Icons.receipt_long_outlined,
          tint: AppColors.statusProcessingBg,
          iconColor: AppColors.statusProcessing,
        ),
        StatTile(
          label: 'Omzet',
          value: formatRupiahCompact(data.totalRevenue),
          icon: Icons.payments_outlined,
          tint: AppColors.statusCompletedBg,
          iconColor: AppColors.statusCompleted,
        ),
      ],
    );
  }

  Widget _statusBreakdown(List<StatusCount> counts) {
    if (counts.isEmpty) {
      return Text('Belum ada data status.', style: Theme.of(context).textTheme.bodySmall);
    }
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: counts
          .map(
            (item) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StatusChip(status: item.status, dense: true),
                  const SizedBox(width: 6),
                  Text(
                    '${item.total}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _lowStock(List<LowStockProduct> items) {
    if (items.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.statusCompletedBg,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: const Row(
          children: [
            Icon(Icons.check_circle_outline, size: 18, color: AppColors.statusCompleted),
            SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                'Semua produk memiliki stok di atas 10.',
                style: TextStyle(fontSize: 12.5, color: AppColors.statusCompleted),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            ProductRow(
              name: items[i].name,
              price: items[i].price,
              subtitle: 'Sisa ${items[i].stock} · ${formatRupiahCompact(items[i].price)}',
              imageUrl: items[i].imageUrl,
            ),
            if (i < items.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  Widget _bestSellers(List<BestSeller> items) {
    if (items.isEmpty) {
      return Text(
        'Belum ada penjualan tercatat.',
        style: Theme.of(context).textTheme.bodySmall,
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            ProductRow(
              name: items[i].name,
              price: items[i].price,
              subtitle: '${items[i].sold} terjual',
              imageUrl: items[i].imageUrl,
            ),
            if (i < items.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  Widget _recentOrders(BuildContext context, List<RecentOrder> orders) {
    if (orders.isEmpty) {
      return Text('Belum ada pesanan.', style: Theme.of(context).textTheme.bodySmall);
    }
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < orders.length; i++) ...[
            InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: orders[i].id)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '#${orders[i].id} · ${orders[i].customerName ?? '-'}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${formatDateTime(orders[i].createdAt)} · ${orders[i].itemCount ?? 0} item',
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatRupiahCompact(orders[i].totalPrice),
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        StatusChip(status: orders[i].status, dense: true),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (i < orders.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }

  Widget _latestProducts(BuildContext context, List<LatestProduct> products) {
    if (products.isEmpty) {
      return Text('Belum ada produk.', style: Theme.of(context).textTheme.bodySmall);
    }
    return SizedBox(
      height: 158,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: products.length,
        separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.md),
        itemBuilder: (context, index) {
          final product = products[index];
          return SizedBox(
            width: 140,
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ProductImage(
                    imageUrl: product.imageUrl,
                    height: 76,
                    width: double.infinity,
                    borderRadius: 0,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          formatRupiahCompact(product.price),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Grafik batang sederhana tanpa dependensi tambahan.
class _SalesChart extends StatelessWidget {
  const _SalesChart({required this.points});

  final List<SalesPoint> points;

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          'Belum ada transaksi dalam 7 hari terakhir.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }

    final maxRevenue = points
        .map((p) => p.revenue.toDouble())
        .fold<double>(0, (a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: SizedBox(
        height: 132,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: points.map((point) {
            final ratio = maxRevenue == 0 ? 0.0 : point.revenue / maxRevenue;
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      point.revenue == 0 ? '-' : formatRupiahCompact(point.revenue),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 8.5, color: AppColors.textMuted),
                    ),
                    const SizedBox(height: 4),
                    // Lebar batang dibatasi agar satu hari data tidak menjadi blok raksasa.
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 44),
                        child: SizedBox(
                          width: double.infinity,
                          child: Container(
                            height: (ratio * 72).clamp(4, 72),
                            decoration: BoxDecoration(
                              color: point.revenue == 0
                                  ? AppColors.border
                                  : AppColors.primary.withValues(alpha: 0.85),
                              borderRadius:
                                  const BorderRadius.vertical(top: Radius.circular(5)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      point.date == null ? '-' : formatDate(point.date).split(' ').take(2).join(' '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 9, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          childAspectRatio: 1.55,
          children: const [
            SkeletonBox(height: 90, radius: AppRadius.md),
            SkeletonBox(height: 90, radius: AppRadius.md),
            SkeletonBox(height: 90, radius: AppRadius.md),
            SkeletonBox(height: 90, radius: AppRadius.md),
          ],
        ),
        const SizedBox(height: AppSpacing.xl),
        const SkeletonBox(height: 132, radius: AppRadius.md),
        const SizedBox(height: AppSpacing.xl),
        const SkeletonBox(height: 120, radius: AppRadius.md),
      ],
    );
  }
}
