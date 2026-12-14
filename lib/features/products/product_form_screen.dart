import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/product_image.dart';
import '../../models/product.dart';
import '../../repositories/repository_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import 'products_providers.dart';

class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({
    super.key,
    this.productId,
  });

  final String? productId;

  bool get isEdit => productId != null;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen> {
  static const int _batchSize = 6;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();
  final _weightController = TextEditingController(text: '1000');
  final _bannerTagController = TextEditingController();
  final _taglineController = TextEditingController();
  final _descriptionController = TextEditingController();

  String? _selectedCategory;
  bool _featured = false;
  final List<String> _images = [];
  int _visibleImagesCount = 0;
  final List<_SpecControllers> _specRows = [];

  bool _initializedFromExisting = false;
  bool _isSaving = false;
  bool _isPickingImages = false;
  bool _showPhotoError = false;

  @override
  void initState() {
    super.initState();
    if (widget.isEdit) {
      final current =
          ref.read(productDetailProvider(widget.productId!)).valueOrNull;
      if (current != null) {
        _populateFromProduct(current);
      }
    } else {
      _specRows.add(_SpecControllers());
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    _weightController.dispose();
    _bannerTagController.dispose();
    _taglineController.dispose();
    _descriptionController.dispose();
    for (final row in _specRows) {
      row.dispose();
    }
    super.dispose();
  }

  void _scheduleProgressiveReveal() {
    if (_visibleImagesCount >= _images.length) return;
    Future<void>.delayed(const Duration(milliseconds: 16), () {
      if (!mounted) return;
      setState(() {
        _visibleImagesCount =
            math.min(_images.length, _visibleImagesCount + _batchSize);
      });
      if (_visibleImagesCount < _images.length) {
        _scheduleProgressiveReveal();
      }
    });
  }

  void _populateFromProduct(Product product) {
    if (_initializedFromExisting) return;
    _initializedFromExisting = true;

    _nameController.text = product.name;
    _selectedCategory = product.category;
    _priceController.text = product.price.toString();
    _stockController.text = product.stock.toString();
    _weightController.text = product.weightGrams.toString();
    _bannerTagController.text = product.bannerTag ?? '';
    _featured = product.featured;
    _taglineController.text = product.tagline;
    _descriptionController.text = product.description.join('\n\n');
    _images
      ..clear()
      ..addAll(product.images);
    _visibleImagesCount = math.min(_images.length, _batchSize);
    if (_visibleImagesCount < _images.length) {
      _scheduleProgressiveReveal();
    }

    for (final row in _specRows) {
      row.dispose();
    }
    _specRows.clear();
    if (product.specs.isEmpty) {
      _specRows.add(_SpecControllers());
    } else {
      for (final spec in product.specs) {
        _specRows.add(
          _SpecControllers(label: spec.label, value: spec.value),
        );
      }
    }
  }

  Future<void> _pickPhotosFromGallery() async {
    setState(() => _isPickingImages = true);
    try {
      final picked =
          await ref.read(mediaPickerServiceProvider).pickGalleryImages();
      if (picked.isNotEmpty && mounted) {
        setState(() {
          _images.addAll(picked);
          _showPhotoError = false;
          _visibleImagesCount = math.min(
            _images.length,
            math.max(_visibleImagesCount, 0) + _batchSize,
          );
        });
        if (_visibleImagesCount < _images.length) {
          _scheduleProgressiveReveal();
        }
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal memilih foto: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isPickingImages = false);
      }
    }
  }

  void _reorderImage(int fromIndex, int toIndex) {
    if (fromIndex == toIndex ||
        fromIndex < 0 ||
        toIndex < 0 ||
        fromIndex >= _images.length ||
        toIndex >= _images.length) {
      return;
    }
    setState(() {
      final moved = _images.removeAt(fromIndex);
      _images.insert(toIndex, moved);
    });
  }

  void _removeImageAt(int index) {
    if (index < 0 || index >= _images.length) return;
    setState(() {
      _images.removeAt(index);
      _visibleImagesCount = math.min(_visibleImagesCount, _images.length);
    });
  }

  Future<void> _save() async {
    final formValid = _formKey.currentState?.validate() ?? false;
    if (_images.isEmpty) {
      setState(() => _showPhotoError = true);
      return;
    }
    if (!formValid) return;

    final effectiveCategory =
        (_selectedCategory != null && _selectedCategory!.isNotEmpty)
            ? _selectedCategory!
            : (ref.read(categoriesProvider).valueOrNull?.firstOrNull?.name ??
                '');
    if (effectiveCategory.isEmpty) {
      showGungSnackBar(
        context,
        'Pilih kategori produk terlebih dahulu.',
        type: GungSnackBarType.error,
      );
      return;
    }

    final descriptions = _descriptionController.text
        .split(RegExp(r'\n\s*\n|\n'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final specs = _specRows
        .map(
          (row) => ProductSpec(
            label: row.labelController.text.trim(),
            value: row.valueController.text.trim(),
          ),
        )
        .where((s) => s.label.isNotEmpty && s.value.isNotEmpty)
        .toList();

    final input = ProductInput(
      name: _nameController.text.trim(),
      category: effectiveCategory,
      price: int.parse(_priceController.text.trim()),
      stock: int.parse(_stockController.text.trim()),
      weightGrams: int.tryParse(_weightController.text.trim()) ?? 1000,
      featured: _featured,
      bannerTag: _bannerTagController.text.trim().isNotEmpty
          ? _bannerTagController.text.trim()
          : null,
      tagline: _taglineController.text.trim(),
      description: descriptions,
      specs: specs,
      images: List<String>.from(_images),
    );

    setState(() => _isSaving = true);
    try {
      if (widget.isEdit) {
        await ref
            .read(productActionsProvider)
            .updateProduct(widget.productId!, input);
      } else {
        await ref.read(productActionsProvider).createProduct(input);
      }
      if (mounted) {
        showGungSnackBar(
          context,
          widget.isEdit
              ? 'Perubahan produk disimpan.'
              : 'Produk baru berhasil ditambahkan.',
          type: GungSnackBarType.success,
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal menyimpan produk: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _toggleArchive(Product product) async {
    final willArchive = !product.isArchived;
    final confirmed = await showConfirmBottomSheet(
      context,
      title: willArchive ? 'Arsipkan Produk?' : 'Pulihkan Produk?',
      message: willArchive
          ? 'Produk "${product.name}" akan disembunyikan dari daftar aktif tanpa menghapus riwayat pesanan.'
          : 'Produk "${product.name}" akan ditampilkan kembali di daftar produk aktif.',
      confirmLabel: willArchive ? 'Arsipkan' : 'Pulihkan',
      isDestructive: willArchive,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await ref
          .read(productActionsProvider)
          .setArchived(product.id, isArchived: willArchive);
      if (mounted) {
        showGungSnackBar(
          context,
          willArchive
              ? 'Produk "${product.name}" diarsipkan.'
              : 'Produk "${product.name}" dipulihkan.',
          type: GungSnackBarType.success,
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal memperbarui arsip produk: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final confirmed = await showConfirmBottomSheet(
      context,
      title: 'Hapus Produk Permanen?',
      message:
          'Produk "${product.name}" akan dihapus permanen. Untuk produk yang sudah memiliki riwayat pesanan, disarankan menggunakan Arsipkan agar katalog tetap rapi.',
      confirmLabel: 'Hapus Permanen',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _isSaving = true);
    try {
      await ref.read(productActionsProvider).deleteProduct(product.id);
      if (mounted) {
        showGungSnackBar(
          context,
          'Produk "${product.name}" berhasil dihapus.',
          type: GungSnackBarType.success,
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal menghapus produk: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEdit) {
      ref.listen<AsyncValue<Product?>>(
        productDetailProvider(widget.productId!),
        (_, next) {
          final loaded = next.valueOrNull;
          if (loaded != null && !_initializedFromExisting && mounted) {
            setState(() => _populateFromProduct(loaded));
          }
        },
      );
    }

    final categoriesAsync = ref.watch(categoriesProvider);
    final productAsync = widget.isEdit
        ? ref.watch(productDetailProvider(widget.productId!))
        : const AsyncData<Product?>(null);

    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              GungPageHeader(
                title: widget.isEdit ? 'Ubah Produk' : 'Tambah Produk',
                showBack: true,
                backButtonKey: const Key('product_form_back_button'),
              ),
              Expanded(
                child: categoriesAsync.when(
                  loading: () => const LoadingStateView(
                    message: 'Menyiapkan form produk...',
                    variant: LoadingSkeletonVariant.detail,
                  ),
                  error: (error, _) => ErrorStateView(
                    message: error.toString(),
                    onRetry: () => ref.invalidate(categoriesProvider),
                  ),
                  data: (categories) {
                    return productAsync.when(
                      loading: () => const LoadingStateView(
                        message: 'Memuat data produk...',
                        variant: LoadingSkeletonVariant.detail,
                      ),
                      error: (error, _) => ErrorStateView(
                        message: error.toString(),
                        onRetry: () => ref.invalidate(
                          productDetailProvider(widget.productId!),
                        ),
                      ),
                      data: (product) {
                        if (widget.isEdit && product == null) {
                          return EmptyStateView(
                            icon: PhosphorIconsRegular.package,
                            title: 'Produk tidak ditemukan',
                            description:
                                'Data produk yang diminta tidak tersedia.',
                          );
                        }

                        final categoryNames =
                            categories.map((c) => c.name).toList();
                        final effectiveCategory = (_selectedCategory != null &&
                                _selectedCategory!.isNotEmpty)
                            ? _selectedCategory!
                            : (categoryNames.isNotEmpty
                                ? categoryNames.first
                                : null);
                        if (effectiveCategory != null &&
                            !categoryNames.contains(effectiveCategory)) {
                          categoryNames.insert(0, effectiveCategory);
                        }

                        final loadedCount = math.min(
                          _images.length,
                          math.max(_visibleImagesCount, 0),
                        );

                        return Form(
                          key: _formKey,
                          child: Column(
                            children: [
                              Expanded(
                                child: SingleChildScrollView(
                                  keyboardDismissBehavior:
                                      ScrollViewKeyboardDismissBehavior.onDrag,
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 8, 16, 20),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      // 1. Kartu Foto (bebas jumlah, minimal 1, grid 3 kolom, drag-reorder, "+" di akhir)
                                      _FormSection(
                                        title: 'Foto Produk',
                                        trailing: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.cobaltSoft,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Text(
                                            '${_images.length} foto',
                                            key: const Key(
                                              'product_photo_count',
                                            ),
                                            style: const TextStyle(
                                              color: AppColors.cobalt,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                        ),
                                        subtitle:
                                            'Minimal 1 foto. Seret untuk atur urutan; foto pertama menjadi sampul.',
                                        borderColor: _showPhotoError
                                            ? AppColors.statusDangerBorder
                                            : AppColors.border,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            GridView.builder(
                                              shrinkWrap: true,
                                              physics:
                                                  const NeverScrollableScrollPhysics(),
                                              itemCount: loadedCount + 1,
                                              gridDelegate:
                                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                                crossAxisCount: 3,
                                                crossAxisSpacing: 10,
                                                mainAxisSpacing: 10,
                                                childAspectRatio: 1,
                                              ),
                                              itemBuilder: (context, index) {
                                                if (index == loadedCount) {
                                                  return _AddPhotoTile(
                                                    key: const Key(
                                                      'product_pick_image_button',
                                                    ),
                                                    isLoading: _isPickingImages,
                                                    onTap: _isPickingImages
                                                        ? null
                                                        : _pickPhotosFromGallery,
                                                  );
                                                }

                                                final source = _images[index];
                                                return _DraggablePhotoTile(
                                                  key: ValueKey(
                                                    'photo_${index}_$source',
                                                  ),
                                                  index: index,
                                                  source: source,
                                                  onReorder: _reorderImage,
                                                  onDelete: () =>
                                                      _removeImageAt(index),
                                                );
                                              },
                                            ),
                                            if (_showPhotoError &&
                                                _images.isEmpty) ...[
                                              const SizedBox(height: 10),
                                              const Text(
                                                'Minimal 1 foto produk wajib ditambahkan.',
                                                style: TextStyle(
                                                  color: AppColors.statusDanger,
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w500,
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 12),

                                      // 2. Kartu Informasi
                                      _FormSection(
                                        title: 'Informasi',
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            TextFormField(
                                              key: const Key(
                                                'product_name_field',
                                              ),
                                              controller: _nameController,
                                              decoration: const InputDecoration(
                                                labelText: 'Nama Produk',
                                                hintText:
                                                    'Contoh: Corebook 14',
                                              ),
                                              validator: (v) {
                                                if ((v ?? '').trim().isEmpty) {
                                                  return 'Nama produk wajib diisi.';
                                                }
                                                return null;
                                              },
                                            ),
                                            const SizedBox(height: 14),
                                            DropdownButtonFormField<String>(
                                              key: const Key(
                                                'product_category_dropdown',
                                              ),
                                              initialValue: effectiveCategory,
                                              decoration: const InputDecoration(
                                                labelText: 'Kategori',
                                              ),
                                              items: categoryNames
                                                  .map(
                                                    (name) => DropdownMenuItem(
                                                      value: name,
                                                      child: Text(name),
                                                    ),
                                                  )
                                                  .toList(),
                                              onChanged: (value) {
                                                setState(
                                                  () =>
                                                      _selectedCategory = value,
                                                );
                                              },
                                              validator: (v) {
                                                if ((v ?? '').isEmpty) {
                                                  return 'Kategori wajib dipilih.';
                                                }
                                                return null;
                                              },
                                            ),
                                            const SizedBox(height: 14),
                                            TextFormField(
                                              key: const Key(
                                                'product_tagline_field',
                                              ),
                                              controller: _taglineController,
                                              decoration: const InputDecoration(
                                                labelText:
                                                    'Ringkasan Singkat (opsional)',
                                                hintText:
                                                    'Laptop 14 inci, RAM 16GB, SSD 512GB',
                                              ),
                                            ),
                                            const SizedBox(height: 14),
                                            TextFormField(
                                              key: const Key(
                                                'product_description_field',
                                              ),
                                              controller:
                                                  _descriptionController,
                                              minLines: 4,
                                              maxLines: 7,
                                              decoration: const InputDecoration(
                                                labelText: 'Deskripsi',
                                                hintText:
                                                    'Tulis detail produk. Pisahkan paragraf dengan baris kosong.',
                                                alignLabelWithHint: true,
                                              ),
                                              validator: (v) {
                                                if ((v ?? '').trim().isEmpty) {
                                                  return 'Deskripsi produk wajib diisi.';
                                                }
                                                return null;
                                              },
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 12),

                                      // 3. Kartu Harga dan Stok
                                      _FormSection(
                                        title: 'Harga dan Stok',
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 3,
                                              child: TextFormField(
                                                key: const Key(
                                                  'product_price_field',
                                                ),
                                                controller: _priceController,
                                                keyboardType:
                                                    TextInputType.number,
                                                inputFormatters: [
                                                  FilteringTextInputFormatter
                                                      .digitsOnly,
                                                ],
                                                decoration:
                                                    const InputDecoration(
                                                  labelText: 'Harga',
                                                  prefixText: 'Rp ',
                                                  hintText: '11490000',
                                                ),
                                                validator: (v) {
                                                  final parsed = int.tryParse(
                                                    (v ?? '').trim(),
                                                  );
                                                  if (parsed == null ||
                                                      parsed <= 0) {
                                                    return 'Harga harus > 0.';
                                                  }
                                                  return null;
                                                },
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              flex: 2,
                                              child: TextFormField(
                                                key: const Key(
                                                  'product_stock_field',
                                                ),
                                                controller: _stockController,
                                                keyboardType:
                                                    TextInputType.number,
                                                inputFormatters: [
                                                  FilteringTextInputFormatter
                                                      .digitsOnly,
                                                ],
                                                decoration:
                                                    const InputDecoration(
                                                  labelText: 'Stok',
                                                  hintText: '10',
                                                ),
                                                validator: (v) {
                                                  final parsed = int.tryParse(
                                                    (v ?? '').trim(),
                                                  );
                                                  if (parsed == null ||
                                                      parsed < 0) {
                                                    return 'Stok >= 0.';
                                                  }
                                                  return null;
                                                },
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 12),

                                      // 3b. Kartu Pengiriman & Promosi Katalog
                                      _FormSection(
                                        title: 'Pengiriman & Sorotan Katalog',
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            TextFormField(
                                              key: const Key(
                                                'product_weight_field',
                                              ),
                                              controller: _weightController,
                                              keyboardType:
                                                  TextInputType.number,
                                              inputFormatters: [
                                                FilteringTextInputFormatter
                                                    .digitsOnly,
                                              ],
                                              decoration: const InputDecoration(
                                                labelText: 'Berat Pengiriman (gram)',
                                                hintText: '1000',
                                                suffixText: 'gr',
                                              ),
                                              validator: (v) {
                                                final parsed = int.tryParse(
                                                  (v ?? '').trim(),
                                                );
                                                if (parsed == null ||
                                                    parsed <= 0) {
                                                  return 'Berat harus > 0 gram.';
                                                }
                                                return null;
                                              },
                                            ),
                                            const SizedBox(height: 12),
                                            TextFormField(
                                              key: const Key(
                                                'product_banner_tag_field',
                                              ),
                                              controller: _bannerTagController,
                                              decoration: const InputDecoration(
                                                labelText:
                                                    'Tag Hero / Sorotan (opsional)',
                                                hintText:
                                                    'Contoh: BEST SELLER · GARANSI 12 BLN',
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            SwitchListTile.adaptive(
                                              key: const Key(
                                                'product_featured_switch',
                                              ),
                                              contentPadding: EdgeInsets.zero,
                                              activeTrackColor:
                                                  AppColors.cobalt,
                                              title: const Text(
                                                'Tampilkan di Hero / Unggulan',
                                                style: TextStyle(fontSize: 14),
                                              ),
                                              subtitle: const Text(
                                                'Tampilkan di slider utama storefront web.',
                                                style: TextStyle(fontSize: 12),
                                              ),
                                              value: _featured,
                                              onChanged: (val) => setState(
                                                () => _featured = val,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 12),

                                      // 4. Kartu Spesifikasi
                                      _FormSection(
                                        title: 'Spesifikasi',
                                        subtitle:
                                            'Pasangan label dan nilai (contoh: Layar — 14 inci IPS 2.2K).',
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            for (var i = 0;
                                                i < _specRows.length;
                                                i++) ...[
                                              if (i > 0)
                                                const SizedBox(height: 10),
                                              Container(
                                                padding: const EdgeInsets.all(10),
                                                decoration: BoxDecoration(
                                                  color: const Color(0xFFFAFAFC),
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                  border: Border.all(
                                                    color: AppColors.border,
                                                  ),
                                                ),
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Expanded(
                                                      flex: 2,
                                                      child: TextFormField(
                                                        controller: _specRows[i]
                                                            .labelController,
                                                        decoration:
                                                            const InputDecoration(
                                                          labelText: 'Label',
                                                          hintText: 'Layar',
                                                        ),
                                                        validator: (v) {
                                                          final label =
                                                              (v ?? '').trim();
                                                          final val = _specRows[i]
                                                              .valueController
                                                              .text
                                                              .trim();
                                                          if (label.isEmpty &&
                                                              val.isNotEmpty) {
                                                            return 'Isi label';
                                                          }
                                                          return null;
                                                        },
                                                      ),
                                                    ),
                                                    const SizedBox(width: 8),
                                                    Expanded(
                                                      flex: 3,
                                                      child: TextFormField(
                                                        controller: _specRows[i]
                                                            .valueController,
                                                        decoration:
                                                            const InputDecoration(
                                                          labelText: 'Nilai',
                                                          hintText: '14 inci IPS',
                                                        ),
                                                        validator: (v) {
                                                          final val =
                                                              (v ?? '').trim();
                                                          final label = _specRows[i]
                                                              .labelController
                                                              .text
                                                              .trim();
                                                          if (val.isEmpty &&
                                                              label.isNotEmpty) {
                                                            return 'Isi nilai';
                                                          }
                                                          return null;
                                                        },
                                                      ),
                                                    ),
                                                    const SizedBox(width: 4),
                                                    IconButton(
                                                      constraints:
                                                          const BoxConstraints(
                                                        minWidth: 44,
                                                        minHeight: 44,
                                                      ),
                                                      tooltip:
                                                          'Hapus baris spesifikasi',
                                                      onPressed: _specRows
                                                                  .length <=
                                                              1
                                                          ? () {
                                                              _specRows[i]
                                                                  .labelController
                                                                  .clear();
                                                              _specRows[i]
                                                                  .valueController
                                                                  .clear();
                                                            }
                                                          : () {
                                                              setState(() {
                                                                final removed =
                                                                    _specRows
                                                                        .removeAt(
                                                                  i,
                                                                );
                                                                removed
                                                                    .dispose();
                                                              });
                                                            },
                                                      icon: Icon(
                                                        PhosphorIconsRegular
                                                            .trash,
                                                        color: AppColors
                                                            .textSecondary,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                            const SizedBox(height: 12),
                                            Align(
                                              alignment: Alignment.centerLeft,
                                              child: OutlinedButton.icon(
                                                onPressed: () {
                                                  setState(() {
                                                    _specRows.add(
                                                      _SpecControllers(),
                                                    );
                                                  });
                                                },
                                                icon: Icon(
                                                  PhosphorIconsRegular.plus,
                                                  size: 18,
                                                ),
                                                label: const Text(
                                                  'Tambah Spesifikasi',
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),

                                      if (widget.isEdit && product != null) ...[
                                        const SizedBox(height: 14),
                                        OutlinedButton.icon(
                                          key: const Key(
                                            'product_archive_button',
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: product.isArchived
                                                ? AppColors.cobalt
                                                : AppColors.statusDanger,
                                            side: BorderSide(
                                              color: product.isArchived
                                                  ? AppColors.cobaltBorder
                                                  : AppColors
                                                      .statusDangerBorder,
                                            ),
                                          ),
                                          onPressed: _isSaving
                                              ? null
                                              : () => _toggleArchive(product),
                                          icon: Icon(
                                            product.isArchived
                                                ? PhosphorIconsRegular.boxArrowUp
                                                : PhosphorIconsRegular.archive,
                                            size: 18,
                                          ),
                                          label: Text(
                                            product.isArchived
                                                ? 'Pulihkan dari Arsip'
                                                : 'Arsipkan Produk',
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        TextButton.icon(
                                          key: const Key(
                                            'product_delete_button',
                                          ),
                                          style: TextButton.styleFrom(
                                            foregroundColor:
                                                AppColors.statusDanger,
                                          ),
                                          onPressed: _isSaving
                                              ? null
                                              : () => _deleteProduct(product),
                                          icon: const Icon(
                                            PhosphorIconsRegular.trash,
                                            size: 18,
                                          ),
                                          label: const Text(
                                            'Hapus Produk Permanen',
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),

                              // Tombol Simpan menempel di bawah
                              Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.fromLTRB(16, 12, 16, 16),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.92),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(24),
                                  ),
                                  border: const Border(
                                    top: BorderSide(
                                      color: AppColors.cardBorder,
                                      width: 1.2,
                                    ),
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: AppColors.cardShadow,
                                      blurRadius: 18,
                                      offset: Offset(0, -6),
                                    ),
                                  ],
                                ),
                                child: SafeArea(
                                  top: false,
                                  child: FilledButton(
                                    key: const Key('product_save_button'),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: AppColors.activeBlack,
                                      foregroundColor: Colors.white,
                                      minimumSize:
                                          const Size(double.infinity, 52),
                                    ),
                                    onPressed: _isSaving ? null : _save,
                                    child: _isSaving
                                        ? const InlineShimmerPill(
                                            width: 72,
                                            height: 12,
                                          )
                                        : Text(
                                            widget.isEdit
                                                ? 'Simpan Perubahan'
                                                : 'Simpan Produk',
                                          ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddPhotoTile extends StatelessWidget {
  const _AddPhotoTile({
    super.key,
    required this.isLoading,
    required this.onTap,
  });

  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.cobaltSoft,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.cobaltBorder,
              width: 1.3,
            ),
          ),
          alignment: Alignment.center,
          child: isLoading
              ? const InlineShimmerPill(
                  width: 34,
                  height: 10,
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      PhosphorIconsRegular.plus,
                      size: 26,
                      color: AppColors.cobalt,
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Tambah',
                      style: TextStyle(
                        color: AppColors.cobalt,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _DraggablePhotoTile extends StatelessWidget {
  const _DraggablePhotoTile({
    super.key,
    required this.index,
    required this.source,
    required this.onReorder,
    required this.onDelete,
  });

  final int index;
  final String source;
  final void Function(int fromIndex, int toIndex) onReorder;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isCover = index == 0;

    return DragTarget<int>(
      onWillAcceptWithDetails: (details) => details.data != index,
      onAcceptWithDetails: (details) => onReorder(details.data, index),
      builder: (context, candidateData, rejectedData) {
        final isHovered = candidateData.isNotEmpty;

        final tileBody = AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isHovered || isCover
                  ? AppColors.cobalt
                  : AppColors.cardBorder,
              width: isHovered ? 2.2 : (isCover ? 1.6 : 1.0),
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Stack(
              fit: StackFit.expand,
              children: [
                ProductImage(
                  source: source,
                  borderRadius: 15,
                  cacheWidth: 360,
                ),
                if (isCover)
                  Positioned(
                    left: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.cobalt,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'Sampul',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onDelete,
                    child: Semantics(
                      button: true,
                      label: 'Hapus foto ${index + 1}',
                      child: SizedBox(
                        key: Key('product_delete_image_$index'),
                        width: 48,
                        height: 48,
                        child: Align(
                          alignment: Alignment.topRight,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color:
                                    AppColors.activeBlack.withValues(alpha: 0.8),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                PhosphorIconsRegular.x,
                                size: 14,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );

        return LongPressDraggable<int>(
          data: index,
          feedback: Material(
            color: Colors.transparent,
            child: SizedBox(
              width: 96,
              height: 96,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.cobaltShadow,
                      blurRadius: 18,
                      offset: Offset(0, 8),
                    ),
                  ],
                ),
                child: ProductImage(
                  source: source,
                  width: 96,
                  height: 96,
                  borderRadius: 16,
                  cacheWidth: 280,
                ),
              ),
            ),
          ),
          childWhenDragging: Opacity(
            opacity: 0.35,
            child: tileBody,
          ),
          child: tileBody,
        );
      },
    );
  }
}

class _FormSection extends StatelessWidget {
  const _FormSection({
    required this.title,
    this.subtitle,
    this.trailing,
    this.borderColor = AppColors.border,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Color borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GungCard(
      padding: const EdgeInsets.all(18),
      borderColor: borderColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle!,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _SpecControllers {
  _SpecControllers({String label = '', String value = ''})
      : labelController = TextEditingController(text: label),
        valueController = TextEditingController(text: value);

  final TextEditingController labelController;
  final TextEditingController valueController;

  void dispose() {
    labelController.dispose();
    valueController.dispose();
  }
}
