import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../models/product_model.dart';
import '../providers/category_provider.dart';
import '../providers/product_provider.dart';
import '../services/api_client.dart';
import '../utils/validators.dart';
import '../widgets/common_widgets.dart';
import '../widgets/form_widgets.dart';

/// Form tambah/edit produk. Bila [product] null berarti mode tambah.
class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key, this.product});

  final ProductModel? product;

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();

  int? _categoryId;
  // XFile + bytes dipakai, bukan path file: di Flutter Web tidak ada path
  // nyata (image_picker mengembalikan blob), sehingga Image.file dan
  // MultipartFile.fromPath tidak bisa dipakai.
  XFile? _image;
  Uint8List? _imageBytes;
  bool _removeExistingImage = false;
  bool _saving = false;
  bool _loadingCategories = true;

  bool get _isEdit => widget.product != null;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    if (product != null) {
      _nameController.text = product.name;
      _descriptionController.text = product.description ?? '';
      _priceController.text = product.price.toStringAsFixed(0);
      _stockController.text = '${product.stock}';
      _categoryId = product.categoryId;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final categories = context.read<CategoryProvider>();
      if (categories.items.isEmpty) await categories.load();
      if (!mounted) return;
      setState(() {
        _loadingCategories = false;
        _categoryId ??= categories.items.isNotEmpty ? categories.items.first.id : null;
      });
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picker = ImagePicker();
      // Jangan kirim maxWidth/imageQuality di web. image_picker_for_web
      // 3.1.1 me-resize lewat canvas lalu memanggil revokeObjectURL pada blob
      // aslinya, sehingga readAsBytes() gagal dengan "Could not load Blob
      // from its URL". Di web gambar diambil apa adanya.
      final picked = await picker.pickImage(
        source: source,
        maxWidth: kIsWeb ? null : 1600,
        imageQuality: kIsWeb ? null : 85,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        AppSnack.error(context, 'File gambar kosong atau tidak bisa dibaca.');
        return;
      }
      // Di web gambar tidak dikompresi, jadi foto kamera bisa melewati batas
      // backend. Ditolak di sini agar pesannya jelas, bukan error 400 nanti.
      const maxBytes = 2 * 1024 * 1024;
      if (bytes.length > maxBytes) {
        final sizeMb = (bytes.length / (1024 * 1024)).toStringAsFixed(1);
        AppSnack.error(context, 'Ukuran gambar $sizeMb MB melebihi batas 2 MB. Pilih gambar lain.');
        return;
      }
      setState(() {
        _image = picked;
        _imageBytes = bytes;
        _removeExistingImage = false;
      });
    } catch (err) {
      if (!mounted) return;
      AppSnack.error(context, 'Gagal memilih gambar: $err');
    }
  }

  void _showImageOptions() {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Pilih dari galeri'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Ambil foto'),
              onTap: () {
                Navigator.of(sheetContext).pop();
                _pickImage(ImageSource.camera);
              },
            ),
            if (_hasImage)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: AppColors.danger),
                title: const Text('Hapus gambar', style: TextStyle(color: AppColors.danger)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  setState(() {
                    _image = null;
                    _imageBytes = null;
                    _removeExistingImage = true;
                  });
                },
              ),
            const SizedBox(height: AppSpacing.sm),
          ],
        ),
      ),
    );
  }

  bool get _hasImage =>
      _image != null ||
      (!_removeExistingImage && (widget.product?.imageUrl?.isNotEmpty ?? false));

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_categoryId == null) {
      AppSnack.error(context, 'Pilih kategori terlebih dahulu');
      return;
    }

    setState(() => _saving = true);
    final products = context.read<ProductProvider>();
    final price = num.parse(_priceController.text.replaceAll('.', '').replaceAll(',', '.'));
    final stock = int.parse(_stockController.text);

    try {
      if (_isEdit) {
        var updated = await products.updateProduct(
          widget.product!.id,
          categoryId: _categoryId!,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          price: price,
          stock: stock,
          image: _imageBytes,
          imageName: _image?.name,
        );
        // "Hapus gambar" pada produk yang sudah punya gambar dikirim terpisah.
        if (_removeExistingImage && widget.product!.imageUrl != null) {
          updated = await products.deleteImage(widget.product!.id);
        }
        products.patch(updated);
        if (!mounted) return;
        AppSnack.success(context, 'Produk berhasil diperbarui');
      } else {
        await products.createProduct(
          categoryId: _categoryId!,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          price: price,
          stock: stock,
          image: _imageBytes,
          imageName: _image?.name,
        );
        if (!mounted) return;
        AppSnack.success(context, 'Produk berhasil ditambahkan');
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (err) {
      if (!mounted) return;
      AppSnack.error(context, err.message);
    } catch (err) {
      if (!mounted) return;
      AppSnack.error(context, 'Gagal menyimpan produk: $err');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = context.watch<CategoryProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(_isEdit ? 'Edit Produk' : 'Tambah Produk')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: [
              _imagePicker(),
              const SizedBox(height: AppSpacing.xl),
              AppTextField(
                label: 'Nama produk',
                controller: _nameController,
                hint: 'Contoh: Brownies Fudgy Almond',
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                validator: Validators.name,
              ),
              const SizedBox(height: AppSpacing.lg),
              AppTextField(
                label: 'Deskripsi',
                controller: _descriptionController,
                hint: 'Ukuran, isi, dan bahan utama produk',
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                validator: (value) {
                  if (value != null && value.length > 2000) {
                    return 'Deskripsi maksimal 2000 karakter';
                  }
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.lg),
              _categoryPicker(categories),
              const SizedBox(height: AppSpacing.lg),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: AppTextField(
                      label: 'Harga (Rp)',
                      controller: _priceController,
                      hint: '95000',
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.next,
                      validator: Validators.price,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppTextField(
                      label: 'Stok',
                      controller: _stockController,
                      hint: '20',
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      textInputAction: TextInputAction.done,
                      validator: Validators.stock,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton(
                onPressed: _saving || _loadingCategories ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : Text(_isEdit ? 'Simpan perubahan' : 'Tambahkan produk'),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Gambar maksimal 2 MB dengan format JPG, PNG, atau WEBP.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imagePicker() {
    final existingUrl = _removeExistingImage ? null : widget.product?.imageUrl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Gambar produk',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: _saving ? null : _showImageOptions,
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: _imageBytes != null
                ? Image.memory(_imageBytes!, fit: BoxFit.cover)
                : existingUrl != null
                    ? ProductImage(
                        imageUrl: existingUrl,
                        width: double.infinity,
                        height: 180,
                        borderRadius: 0,
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add_photo_alternate_outlined,
                              size: 32, color: AppColors.textMuted),
                          SizedBox(height: AppSpacing.sm),
                          Text(
                            'Ketuk untuk memilih gambar',
                            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
          ),
        ),
        if (_image != null || (_removeExistingImage && widget.product?.imageUrl != null))
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              _image != null
                  ? 'Gambar baru dipilih: ${_image!.name}'
                  : 'Gambar lama akan dihapus saat disimpan.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
      ],
    );
  }

  Widget _categoryPicker(CategoryProvider categories) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Kategori',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 6),
        if (_loadingCategories)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
            child: LinearProgressIndicator(),
          )
        else if (categories.items.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.statusPendingBg,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: const Text(
              'Belum ada kategori. Tambahkan kategori terlebih dahulu di tab Kategori.',
              style: TextStyle(fontSize: 12.5),
            ),
          )
        else
          DropdownButtonFormField<int>(
            initialValue: _categoryId,
            isExpanded: true,
            decoration: const InputDecoration(
              prefixIcon: Icon(Icons.category_outlined, size: 19),
            ),
            hint: const Text('Pilih kategori'),
            items: categories.items
                .map(
                  (category) => DropdownMenuItem(
                    value: category.id,
                    child: Text(category.name, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: _saving ? null : (value) => setState(() => _categoryId = value),
            validator: (value) => value == null ? 'Kategori wajib dipilih' : null,
          ),
      ],
    );
  }
}
