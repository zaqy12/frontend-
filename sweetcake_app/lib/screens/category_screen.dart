import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/category_model.dart';
import '../providers/auth_provider.dart';
import '../providers/category_provider.dart';
import '../services/api_client.dart';
import '../widgets/common_widgets.dart';
import '../widgets/form_widgets.dart';
import 'product_list_screen.dart';

/// Halaman kategori.
///   - Admin: CRUD kategori (tab di dalam shell).
///   - Pelanggan: daftar kategori untuk menjelajah produk.
class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, this.standalone = false});

  /// True bila dibuka sebagai route penuh (bukan tab), sehingga perlu tombol kembali.
  final bool standalone;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CategoryProvider>().load();
    });
  }

  Future<void> _openForm({CategoryModel? category}) async {
    final categories = context.read<CategoryProvider>();
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CategoryFormSheet(category: category, provider: categories),
    );
    if (result == true && mounted) {
      AppSnack.success(context, category == null ? 'Kategori ditambahkan' : 'Kategori diperbarui');
    }
  }

  Future<void> _delete(CategoryModel category) async {
    final confirmed = await confirmDialog(
      context,
      title: 'Hapus kategori?',
      message:
          '"${category.name}" akan dihapus. Kategori yang masih memiliki produk tidak dapat dihapus.',
    );
    if (!confirmed || !mounted) return;
    try {
      await context.read<CategoryProvider>().delete(category.id);
      if (!mounted) return;
      AppSnack.success(context, 'Kategori berhasil dihapus');
    } on ApiException catch (err) {
      if (!mounted) return;
      AppSnack.error(context, err.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final categories = context.watch<CategoryProvider>();
    final isAdmin = auth.isAdmin;

    return Scaffold(
      appBar: widget.standalone ? AppBar(title: const Text('Kategori')) : null,
      body: SafeArea(
        top: !widget.standalone,
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PageHeader(
              title: isAdmin ? 'Kelola Kategori' : 'Kategori Kue',
              subtitle: isAdmin
                  ? '${categories.items.length} kategori terdaftar'
                  : 'Jelajahi kue berdasarkan jenisnya',
              trailing: isAdmin
                  ? FilledButton.icon(
                      onPressed: () => _openForm(),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 42),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Tambah'),
                    )
                  : null,
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: categories.load,
                child: _body(categories, isAdmin),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(CategoryProvider categories, bool isAdmin) {
    if (categories.loading && categories.items.isEmpty) {
      return ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: 5,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (_, __) => const SkeletonBox(height: 68, radius: AppRadius.md),
      );
    }

    if (categories.error != null && categories.items.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 60),
          ErrorState(message: categories.error!, onRetry: categories.load),
        ],
      );
    }

    if (categories.items.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 40),
          EmptyState(
            icon: Icons.category_outlined,
            title: 'Belum ada kategori',
            message: isAdmin
                ? 'Tambahkan kategori pertama, misalnya "Kue Ulang Tahun".'
                : 'Kategori akan muncul setelah admin menambahkannya.',
            actionLabel: isAdmin ? 'Tambah kategori' : null,
            onAction: isAdmin ? () => _openForm() : null,
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.xxl),
      itemCount: categories.items.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        final category = categories.items[index];
        return Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ProductCatalogScreen(initialCategory: category),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primarySoft,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: const Icon(Icons.cake_outlined, size: 21, color: AppColors.primary),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category.name,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                        ),
                        if (category.description != null &&
                            category.description!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            category.description!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                          ),
                        ],
                        const SizedBox(height: 3),
                        Text(
                          '${category.productCount ?? 0} produk',
                          style: const TextStyle(fontSize: 11, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                  ),
                  if (isAdmin)
                    PopupMenuButton<String>(
                      tooltip: 'Aksi kategori',
                      icon: const Icon(Icons.more_vert, size: 19),
                      onSelected: (value) {
                        if (value == 'edit') _openForm(category: category);
                        if (value == 'delete') _delete(category);
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit kategori')),
                        PopupMenuItem(value: 'delete', child: Text('Hapus kategori')),
                      ],
                    )
                  else
                    const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Bottom sheet form tambah/edit kategori.
class _CategoryFormSheet extends StatefulWidget {
  const _CategoryFormSheet({this.category, required this.provider});

  final CategoryModel? category;
  final CategoryProvider provider;

  @override
  State<_CategoryFormSheet> createState() => _CategoryFormSheetState();
}

class _CategoryFormSheetState extends State<_CategoryFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController =
      TextEditingController(text: widget.category?.name ?? '');
  late final TextEditingController _descController =
      TextEditingController(text: widget.category?.description ?? '');
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      if (widget.category == null) {
        await widget.provider.create(
          name: _nameController.text.trim(),
          description: _descController.text.trim(),
        );
      } else {
        await widget.provider.update(
          widget.category!.id,
          name: _nameController.text.trim(),
          description: _descController.text.trim(),
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (err) {
      if (!mounted) return;
      AppSnack.error(context, err.message);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.lg, AppSpacing.lg,
          AppSpacing.lg + bottomInset),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              widget.category == null ? 'Tambah Kategori' : 'Edit Kategori',
              style: AppTheme.heading(size: 20),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Nama kategori',
              controller: _nameController,
              hint: 'Contoh: Kue Ulang Tahun',
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) return 'Nama kategori wajib diisi';
                if (value.trim().length < 2) return 'Nama kategori minimal 2 karakter';
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            AppTextField(
              label: 'Deskripsi (opsional)',
              controller: _descController,
              hint: 'Penjelasan singkat tentang kategori ini',
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text('Simpan'),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: _saving ? null : () => Navigator.of(context).pop(false),
              child: const Text('Batal'),
            ),
          ],
        ),
      ),
    );
  }
}
