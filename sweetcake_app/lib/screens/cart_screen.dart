import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../providers/order_provider.dart';
import '../services/api_client.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import '../widgets/form_widgets.dart';
import 'order_detail_screen.dart';
import 'product_list_screen.dart';

/// Keranjang belanja + form checkout.
class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final _notesController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _checkout() async {
    final cart = context.read<CartProvider>();
    if (cart.isEmpty) return;

    setState(() => _submitting = true);
    try {
      final order = await context.read<OrderProvider>().createOrder(
            items: cart.items
                .map((item) => (productId: item.productId, quantity: item.quantity))
                .toList(),
            notes: _notesController.text,
          );
      if (!mounted) return;
      cart.clear();
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.check_circle_outline, color: AppColors.success, size: 36),
          title: const Text('Pesanan dibuat'),
          content: Text(
            'Pesanan #${order.id} dengan total ${formatRupiah(order.totalPrice)} '
            'sudah masuk. Admin akan segera memprosesnya.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Lihat pesanan'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => OrderDetailScreen(orderId: order.id)),
      );
    } on ApiException catch (err) {
      if (!mounted) return;
      AppSnack.error(context, err.message);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang'),
        actions: [
          if (!cart.isEmpty)
            TextButton(
              onPressed: _submitting
                  ? null
                  : () async {
                      final confirmed = await confirmDialog(
                        context,
                        title: 'Kosongkan keranjang?',
                        message: 'Semua produk di keranjang akan dihapus.',
                        confirmLabel: 'Kosongkan',
                      );
                      if (confirmed) cart.clear();
                    },
              child: const Text('Kosongkan'),
            ),
        ],
      ),
      body: cart.isEmpty
          ? EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'Keranjang masih kosong',
              message: 'Jelajahi katalog dan tambahkan kue favorit Anda.',
              actionLabel: 'Lihat katalog',
              onAction: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProductCatalogScreen()),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, 120),
              children: [
                ...cart.items.map(
                  (item) => Container(
                    margin: const EdgeInsets.only(bottom: AppSpacing.md),
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        ProductImage(
                          imageUrl: item.imageUrl,
                          width: 62,
                          height: 62,
                          borderRadius: AppRadius.sm,
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                formatRupiahCompact(item.price),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: AppSpacing.sm),
                              Row(
                                children: [
                                  QuantityStepper(
                                    value: item.quantity,
                                    max: item.stock,
                                    onChanged: (value) =>
                                        context.read<CartProvider>().setQuantity(item.productId, value),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'Hapus dari keranjang',
                                    onPressed: () =>
                                        context.read<CartProvider>().remove(item.productId),
                                    icon: const Icon(Icons.delete_outline, size: 19),
                                    color: AppColors.danger,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                AppTextField(
                  label: 'Catatan pesanan (opsional)',
                  controller: _notesController,
                  hint: 'Contoh: tulisan pada kue, jam pengambilan',
                  maxLines: 3,
                ),
              ],
            ),
      bottomSheet: cart.isEmpty
          ? null
          : Container(
              padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg,
                  AppSpacing.md + bottomPadding),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        '${cart.count} item',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const Spacer(),
                      const Text('Total  ', style: TextStyle(fontSize: 13)),
                      Text(
                        formatRupiah(cart.total),
                        style: AppTheme.heading(size: 18, weight: FontWeight.w700)
                            .copyWith(color: AppColors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _submitting ? null : _checkout,
                      child: _submitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Buat pesanan'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
