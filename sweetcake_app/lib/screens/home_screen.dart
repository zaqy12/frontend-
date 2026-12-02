import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../providers/auth_provider.dart';
import '../providers/category_provider.dart';
import '../providers/order_provider.dart';
import '../providers/product_provider.dart';
import '../widgets/common_widgets.dart';
import '../widgets/product_card.dart';
import 'cart_screen.dart';
import 'product_list_screen.dart';

/// Beranda pelanggan: sambutan, kategori, produk terbaru, dan keranjang.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ProductProvider _products;
  late final CategoryProvider _categories;

  @override
  void initState() {
    super.initState();
    _products = context.read<ProductProvider>();
    _categories = context.read<CategoryProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _products.setSearch('');
      _products.setCategory(null);
      _products.load();
      if (_categories.items.isEmpty) _categories.load();
    });
  }

  Future<void> _refresh() async {
    await Future.wait([_products.load(), _categories.load(silent: true)]);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final products = context.watch<ProductProvider>();
    final categories = context.watch<CategoryProvider>();
    final cart = context.watch<CartProvider>();
    final firstName = (auth.user?.name ?? 'Pelanggan').split(' ').first;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Halo, $firstName',
                                    style: AppTheme.heading(size: 26)),
                                const SizedBox(height: 2),
                                Text(
                                  'Mau pesan kue apa hari ini?',
                                  style: Theme.of(context).textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          _CartButton(
                            count: cart.count,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => const CartScreen()),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _SearchBar(
                        initial: products.search,
                        onSubmitted: (value) {
                          products.setSearch(value);
                          products.load();
                        },
                      ),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: _PromoBanner(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CartScreen()),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.xl, AppSpacing.lg, 0),
                  child: const SectionHeader(
                    title: 'Kategori',
                    subtitle: 'Pilih jenis kue favorit Anda',
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SizedBox(
                  // Tinggi pasti: padding vertikal ListView (AppSpacing.md × 2)
                  // + tinggi satu bubble. Sebelumnya dipatok 92 sehingga isinya
                  // (ikon 56 + teks 2 baris) melampaui kotak dan muncul
                  // "RenderFlex overflowed".
                  height: AppSpacing.md * 2 + _CategoryBubble.totalHeight,
                  child: _categoryStrip(categories),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
                  child: SectionHeader(
                    title: 'Produk terbaru',
                    subtitle: '${products.total} produk tersedia',
                    actionLabel: 'Lihat semua',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ProductCatalogScreen()),
                    ),
                  ),
                ),
              ),
              ..._productSlivers(products),
              const SliverToBoxAdapter(child: SizedBox(height: AppSpacing.xxl)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryStrip(CategoryProvider categories) {
    if (categories.loading && categories.items.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
        child: Row(
          children: [
            SkeletonBox(width: 72, height: 72, radius: 36),
            SizedBox(width: 12),
            SkeletonBox(width: 72, height: 72, radius: 36),
            SizedBox(width: 12),
            SkeletonBox(width: 72, height: 72, radius: 36),
          ],
        ),
      );
    }

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
      itemCount: categories.items.length + 1,
      separatorBuilder: (_, __) => const SizedBox(width: AppSpacing.lg),
      itemBuilder: (context, index) {
        if (index == 0) {
          return _CategoryBubble(
            label: 'Semua',
            icon: Icons.apps_rounded,
            selected: true,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ProductCatalogScreen(),
              ),
            ),
          );
        }
        final category = categories.items[index - 1];
        return _CategoryBubble(
          label: category.name,
          icon: _iconForCategory(category),
          selected: false,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ProductCatalogScreen(initialCategory: category),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _productSlivers(ProductProvider products) {
    if (products.loading && products.items.isEmpty) {
      return [
        SliverPadding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: AppSpacing.md,
              crossAxisSpacing: AppSpacing.md,
              childAspectRatio: 0.74,
            ),
            delegate: SliverChildBuilderDelegate(
              (_, __) => const ProductCardSkeleton(),
              childCount: 4,
            ),
          ),
        ),
      ];
    }

    if (products.error != null) {
      return [
        SliverToBoxAdapter(
          child: ErrorState(message: products.error!, onRetry: products.load),
        ),
      ];
    }

    final items = products.items.take(6).toList();
    if (items.isEmpty) {
      return [
        const SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.cake_outlined,
            title: 'Belum ada produk',
            message: 'Produk akan muncul di sini setelah admin menambahkannya.',
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: AppSpacing.md,
            crossAxisSpacing: AppSpacing.md,
            childAspectRatio: 0.74,
          ),
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final product = items[index];
              return ProductCard(
                product: product,
                onTap: () => openProduct(context, product),
              );
            },
            childCount: items.length,
          ),
        ),
      ),
    ];
  }
}

/// Membuka detail produk (dipakai beberapa layar).
void openProduct(BuildContext context, ProductModel product) {
  Navigator.of(context).pushNamed('/product-detail', arguments: product);
}

IconData _iconForCategory(CategoryModel category) {
  final name = category.name.toLowerCase();
  if (name.contains('ulang tahun')) return Icons.cake_rounded;
  if (name.contains('brownies')) return Icons.square_rounded;
  if (name.contains('donat')) return Icons.donut_large_rounded;
  if (name.contains('cookies')) return Icons.cookie_rounded;
  if (name.contains('cupcake')) return Icons.icecream_rounded;
  if (name.contains('roti')) return Icons.bakery_dining_rounded;
  return Icons.local_cafe_rounded;
}

/// Satu tombol kategori di beranda.
///
/// Semua ukuran bagian ditetapkan supaya tinggi totalnya pasti, sehingga nama
/// kategori panjang (dua baris) tidak membuat RenderFlex overflow.
class _CategoryBubble extends StatelessWidget {
  const _CategoryBubble({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  static const double iconSize = 52;
  static const double labelHeight = 28;
  static const double _gap = 6;

  /// Tinggi maksimum yang dibutuhkan satu bubble.
  static const double totalHeight = iconSize + _gap + labelHeight;

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox(
        width: 76,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: iconSize,
              height: iconSize,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: selected ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Icon(
                icon,
                size: 24,
                color: selected ? Colors.white : AppColors.primary,
              ),
            ),
            const SizedBox(height: _gap),
            SizedBox(
              height: labelHeight,
              child: Text(
                label,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.25,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends StatefulWidget {
  const _SearchBar({required this.initial, required this.onSubmitted});

  final String initial;
  final ValueChanged<String> onSubmitted;

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      textInputAction: TextInputAction.search,
      onSubmitted: widget.onSubmitted,
      onTapOutside: (_) => FocusScope.of(context).unfocus(),
      decoration: InputDecoration(
        hintText: 'Cari kue, brownies, donat...',
        prefixIcon: const Icon(Icons.search, size: 20),
        suffixIcon: _controller.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Hapus pencarian',
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  _controller.clear();
                  widget.onSubmitted('');
                  setState(() {});
                },
              ),
        filled: true,
        fillColor: AppColors.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
      ),
      onChanged: (_) => setState(() {}),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.lg),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF92400E), Color(0xFFB45309)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Kue segar setiap hari',
                    style: TextStyle(
                      fontFamily: 'PlayfairDisplay',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Dibuat pagi ini, siap diantar ke rumah Anda.',
                    style: TextStyle(fontSize: 12, height: 1.4, color: Colors.white.withValues(alpha: 0.86)),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  InkWell(
                    onTap: onTap,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                      child: const Text(
                        'Pesan sekarang',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Icon(
              Icons.cake_outlined,
              size: 76,
              color: Colors.white.withValues(alpha: 0.22),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartButton extends StatelessWidget {
  const _CartButton({required this.count, required this.onTap});

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Badge.count(
            count: count,
            isLabelVisible: count > 0,
            backgroundColor: AppColors.rose,
            child: const Icon(Icons.shopping_bag_outlined, size: 21),
          ),
        ),
      ),
    );
  }
}
