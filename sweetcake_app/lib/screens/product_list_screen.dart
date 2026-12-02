import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/category_model.dart';
import '../models/product_model.dart';
import '../providers/auth_provider.dart';
import '../providers/category_provider.dart';
import '../providers/product_provider.dart';
import '../utils/formatters.dart';
import '../widgets/common_widgets.dart';
import '../widgets/form_widgets.dart';
import '../widgets/product_card.dart';

/// Membuka halaman detail produk.
void openProduct(BuildContext context, ProductModel product) {
  Navigator.of(context).pushNamed('/product-detail', arguments: product);
}

/// Tab "Produk" di dalam shell.
/// Untuk pelanggan: katalog jual. Untuk admin: kelola produk (CRUD).
class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProductProvider>().load();
      context.read<CategoryProvider>().load(silent: true);
    });
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 240) {
      context.read<ProductProvider>().loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;
    final products = context.watch<ProductProvider>();
    final categories = context.watch<CategoryProvider>();

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: isAdmin ? 'Kelola Produk' : 'Katalog Kue',
              subtitle: isAdmin
                  ? 'Tambah, ubah, dan atur stok produk'
                  : '${products.total} produk siap dipesan',
              trailing: isAdmin
                  ? FilledButton.icon(
                      onPressed: () => Navigator.of(context).pushNamed('/product-form'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah'),
                    )
                  : null,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md, AppSpacing.lg, 0),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (value) {
                  products.setSearch(value);
                  products.load();
                },
                decoration: InputDecoration(
                  hintText: 'Cari produk...',
                  prefixIcon: const Icon(Icons.search, size: 19),
                  isDense: true,
                  suffixIcon: products.search.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Hapus pencarian',
                          icon: const Icon(Icons.close, size: 17),
                          onPressed: () {
                            _searchController.clear();
                            products.setSearch('');
                            products.load();
                          },
                        ),
                ),
              ),
            ),
            SizedBox(
              height: 58,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.md,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: const Text('Semua'),
                      selected: products.categoryId == null,
                      onSelected: (_) {
                        products.setCategory(null);
                        products.load();
                      },
                    ),
                  ),
                  ...categories.items.map(
                    (category) => Padding(
                      padding: const EdgeInsets.only(right: AppSpacing.sm),
                      child: ChoiceChip(
                        label: Text(category.name),
                        selected: products.categoryId == category.id,
                        onSelected: (_) {
                          products.setCategory(category.id);
                          products.load();
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: products.refresh,
                child: _body(products, isAdmin, categories),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(ProductProvider products, bool isAdmin, CategoryProvider categories) {
    if (products.loading && products.items.isEmpty) {
      return GridView.builder(
        padding: const EdgeInsets.all(AppSpacing.lg),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: AppSpacing.md,
          crossAxisSpacing: AppSpacing.md,
          childAspectRatio: 0.74,
        ),
        itemCount: 4,
        itemBuilder: (_, __) => const ProductCardSkeleton(),
      );
    }

    if (products.error != null && products.items.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 60),
          ErrorState(message: products.error!, onRetry: products.refresh),
        ],
      );
    }

    if (products.items.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 40),
          EmptyState(
            icon: Icons.cake_outlined,
            title: products.search.isEmpty ? 'Belum ada produk' : 'Produk tidak ditemukan',
            message: products.search.isEmpty
                ? (isAdmin
                    ? 'Tambahkan produk pertama Anda dengan tombol "Tambah".'
                    : 'Produk akan muncul setelah admin menambahkannya.')
                : 'Coba kata kunci lain atau pilih kategori berbeda.',
            actionLabel: isAdmin && products.search.isEmpty ? 'Tambah produk' : null,
            onAction: isAdmin && products.search.isEmpty
                ? () => Navigator.of(context).pushNamed('/product-form')
                : null,
          ),
        ],
      );
    }

    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xl),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.md,
        crossAxisSpacing: AppSpacing.md,
        childAspectRatio: 0.74,
      ),
      itemCount: products.items.length + (products.hasMore || products.loadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= products.items.length) {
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
        final product = products.items[index];
        if (isAdmin) return _AdminProductTile(product: product);
        return ProductCard(product: product, onTap: () => openProduct(context, product));
      },
    );
  }
}

/// Kartu produk versi admin: tombol edit & hapus.
class _AdminProductTile extends StatelessWidget {
  const _AdminProductTile({required this.product});

  final ProductModel product;

  Future<void> _edit(BuildContext context) async {
    Navigator.of(context).pushNamed('/product-form', arguments: product);
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Hapus produk?',
      message:
          '"${product.name}" akan dihapus permanen. Produk yang sudah pernah dipesan tidak dapat dihapus.',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await context.read<ProductProvider>().deleteProduct(product.id);
      if (!context.mounted) return;
      AppSnack.success(context, 'Produk berhasil dihapus');
    } catch (err) {
      if (!context.mounted) return;
      AppSnack.error(context, '$err');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ProductImage(
                imageUrl: product.imageUrl,
                height: 104,
                width: double.infinity,
                borderRadius: 0,
              ),
              Positioned(
                top: 4,
                right: 4,
                child: Row(
                  children: [
                    _miniAction(
                      icon: Icons.edit_outlined,
                      tooltip: 'Edit produk',
                      onTap: () => _edit(context),
                    ),
                    const SizedBox(width: 4),
                    _miniAction(
                      icon: Icons.delete_outline,
                      tooltip: 'Hapus produk',
                      color: AppColors.danger,
                      onTap: () => _delete(context),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (product.categoryName != null)
                    Text(
                      product.categoryName!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 10.5, color: AppColors.textMuted),
                    ),
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          formatRupiahCompact(product.price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      Text(
                        stockLabel(product.stock),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: product.stock == 0
                              ? AppColors.danger
                              : product.isLowStock
                                  ? AppColors.statusPending
                                  : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniAction({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
    Color color = AppColors.primary,
  }) {
    return Material(
      color: Colors.white.withValues(alpha: 0.94),
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Tooltip(
          message: tooltip,
          child: SizedBox(
            width: 32,
            height: 32,
            child: Icon(icon, size: 16, color: color),
          ),
        ),
      ),
    );
  }
}

/// Halaman katalog mandiri dengan filter kategori awal
/// (dipakai dari beranda dan halaman kategori).
class ProductCatalogScreen extends StatefulWidget {
  const ProductCatalogScreen({super.key, this.initialCategory});

  final CategoryModel? initialCategory;

  @override
  State<ProductCatalogScreen> createState() => _ProductCatalogScreenState();
}

class _ProductCatalogScreenState extends State<ProductCatalogScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final products = context.read<ProductProvider>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      products
        ..setSearch('')
        ..setCategory(widget.initialCategory?.id)
        ..setSort('created_at')
        ..load();
      context.read<CategoryProvider>().load(silent: true);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductProvider>();
    final categories = context.watch<CategoryProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initialCategory?.name ?? 'Semua Produk'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Urutkan',
            icon: const Icon(Icons.sort, size: 20),
            onSelected: (value) {
              products
                ..setSort(value)
                ..load();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(value: 'created_at', child: Text('Terbaru')),
              PopupMenuItem(value: 'price', child: Text('Harga')),
              PopupMenuItem(value: 'name', child: Text('Nama')),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, 0),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onSubmitted: (value) {
                products.setSearch(value);
                products.load();
              },
              decoration: const InputDecoration(
                hintText: 'Cari produk...',
                prefixIcon: Icon(Icons.search, size: 19),
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 56,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.sm,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: ChoiceChip(
                    label: const Text('Semua'),
                    selected: products.categoryId == null,
                    onSelected: (_) {
                      products.setCategory(null);
                      products.load();
                    },
                  ),
                ),
                ...categories.items.map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(category.name),
                      selected: products.categoryId == category.id,
                      onSelected: (_) {
                        products.setCategory(category.id);
                        products.load();
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: products.refresh,
              child: Builder(
                builder: (context) {
                  if (products.loading && products.items.isEmpty) {
                    return GridView.builder(
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        mainAxisSpacing: AppSpacing.md,
                        crossAxisSpacing: AppSpacing.md,
                        childAspectRatio: 0.74,
                      ),
                      itemCount: 4,
                      itemBuilder: (_, __) => const ProductCardSkeleton(),
                    );
                  }
                  if (products.items.isEmpty) {
                    return ListView(
                      children: [
                        const SizedBox(height: 40),
                        EmptyState(
                          icon: Icons.search_off_rounded,
                          title: 'Produk tidak ditemukan',
                          message: 'Coba kata kunci lain atau pilih kategori berbeda.',
                        ),
                      ],
                    );
                  }
                  return GridView.builder(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      mainAxisSpacing: AppSpacing.md,
                      crossAxisSpacing: AppSpacing.md,
                      childAspectRatio: 0.74,
                    ),
                    itemCount: products.items.length,
                    itemBuilder: (context, index) {
                      final product = products.items[index];
                      return ProductCard(
                        product: product,
                        onTap: () => openProduct(context, product),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
