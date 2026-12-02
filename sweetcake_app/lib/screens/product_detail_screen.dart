import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/product_model.dart';
import '../providers/order_provider.dart';
import '../providers/product_provider.dart';
import '../services/api_client.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';

/// Halaman detail produk: informasi lengkap + tambah ke keranjang.
class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, required this.product});

  final ProductModel product;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late ProductModel _product;
  int _quantity = 1;
  bool _refreshing = false;

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    _refreshProduct();
  }

  /// Data dari daftar bisa saja sudah usang (stok berubah) — ambil yang terbaru.
  Future<void> _refreshProduct() async {
    setState(() => _refreshing = true);
    try {
      final fresh = await context.read<ProductProvider>().fetchDetail(_product.id);
      if (!mounted) return;
      setState(() {
        _product = fresh;
        if (_quantity > fresh.stock && fresh.stock > 0) _quantity = fresh.stock;
      });
    } on ApiException catch (err) {
      if (!mounted) return;
      AppSnack.error(context, err.message);
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _addToCart({bool checkout = false}) {
    if (!_product.inStock) return;
    final cart = context.read<CartProvider>();
    cart.add(
      productId: _product.id,
      name: _product.name,
      price: _product.price,
      stock: _product.stock,
      quantity: _quantity,
      imageUrl: _product.imageUrl,
    );
    if (checkout) {
      Navigator.of(context).pushNamed('/cart');
    } else {
      AppSnack.success(context, '${_product.name} ditambahkan ke keranjang');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            backgroundColor: AppColors.background,
            surfaceTintColor: Colors.transparent,
            leading: Padding(
              padding: const EdgeInsets.all(6),
              child: Material(
                color: AppColors.surface,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Kembali',
                  icon: const Icon(Icons.arrow_back, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
            actions: [
              if (cart.count > 0)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Material(
                    color: AppColors.surface,
                    shape: const CircleBorder(),
                    child: Badge.count(
                      count: cart.count,
                      backgroundColor: AppColors.rose,
                      child: IconButton(
                        tooltip: 'Keranjang',
                        icon: const Icon(Icons.shopping_bag_outlined, size: 20),
                        onPressed: () => Navigator.of(context).pushNamed('/cart'),
                      ),
                    ),
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Hero(
                tag: 'product-${_product.id}',
                child: ProductImage(
                  imageUrl: _product.imageUrl,
                  width: double.infinity,
                  height: double.infinity,
                  borderRadius: 0,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (_product.categoryName != null)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            _product.categoryName!,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      const Spacer(),
                      if (_refreshing)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(_product.name, style: AppTheme.heading(size: 26)),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatRupiah(_product.price),
                        style: AppTheme.heading(size: 22, weight: FontWeight.w700)
                            .copyWith(color: AppColors.primary),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 3),
                        child: Text(
                          stockLabel(_product.stock),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: _product.inStock ? AppColors.success : AppColors.danger,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Deskripsi', style: AppTheme.heading(size: 17)),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    (_product.description == null || _product.description!.isEmpty)
                        ? 'Belum ada deskripsi untuk produk ini.'
                        : _product.description!,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Row(
                    children: [
                      const Text(
                        'Jumlah',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                      const Spacer(),
                      QuantityStepper(
                        value: _quantity,
                        max: _product.stock == 0 ? 1 : _product.stock,
                        onChanged: (value) => setState(() => _quantity = value),
                      ),
                    ],
                  ),
                  SizedBox(height: 96 + bottomPadding),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomSheet: Container(
        padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg,
            AppSpacing.md + bottomPadding),
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: Row(
          children: [
            OutlinedButton(
              onPressed: _product.inStock ? () => _addToCart() : null,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: const Icon(Icons.add_shopping_cart, size: 20),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: FilledButton(
                onPressed: _product.inStock ? () => _addToCart(checkout: true) : null,
                child: Text(
                  _product.inStock
                      ? 'Beli sekarang • ${formatRupiahCompact(_product.price * _quantity)}'
                      : 'Stok habis',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
