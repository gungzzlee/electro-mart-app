import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/widgets/async_state_view.dart';
import '../../models/category.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import 'products_providers.dart';

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  Future<void> _showCategoryBottomSheet(
    BuildContext context,
    WidgetRef ref, {
    ProductCategoryItem? existing,
  }) async {
    final savedName = await showGungBottomSheet<String>(
      context,
      builder: (_) => _CategoryFormBottomSheet(
        initialName: existing?.name ?? '',
      ),
    );
    if (savedName == null) return;

    try {
      if (existing == null) {
        await ref.read(productActionsProvider).createCategory(savedName);
      } else {
        await ref.read(productActionsProvider).updateCategory(
              id: existing.id,
              name: savedName,
            );
      }
      if (context.mounted) {
        showGungSnackBar(
          context,
          existing == null
              ? 'Kategori "$savedName" ditambahkan.'
              : 'Kategori diperbarui menjadi "$savedName".',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (context.mounted) {
        showGungSnackBar(
          context,
          e.toString(),
          type: GungSnackBarType.error,
        );
      }
    }
  }

  Future<void> _confirmDeleteCategory(
    BuildContext context,
    WidgetRef ref,
    ProductCategoryItem category,
  ) async {
    final confirmed = await showConfirmBottomSheet(
      context,
      title: 'Hapus Kategori "${category.name}"?',
      message:
          'Kategori hanya dapat dihapus jika sudah tidak dipakai oleh produk mana pun.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    try {
      await ref.read(productActionsProvider).deleteCategory(category.id);
      if (context.mounted) {
        showGungSnackBar(
          context,
          'Kategori "${category.name}" dihapus.',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (context.mounted) {
        showGungSnackBar(
          context,
          e.toString(),
          type: GungSnackBarType.error,
        );
      }
    }
  }

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(allProductsCountProvider);
    ref.invalidate(categoriesProvider);
    await ref.read(categoriesProvider.future);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoriesProvider);
    final products =
        ref.watch(allProductsCountProvider).valueOrNull ?? const [];

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              GungPageHeader(
                title: 'Kategori',
                showBack: true,
                backButtonKey: const Key('categories_back_button'),
                actions: [
                  CircleIconButton(
                    key: const Key('category_add_button'),
                    icon: PhosphorIconsRegular.plus,
                    tooltip: 'Tambah Kategori',
                    isActive: true,
                    onPressed: () => _showCategoryBottomSheet(context, ref),
                  ),
                ],
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.cobalt,
                  onRefresh: () => _refresh(ref),
                  child: categoriesAsync.when(
                    loading: () => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 8),
                        LoadingStateView(message: 'Memuat daftar kategori...'),
                      ],
                    ),
                    error: (error, _) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 64),
                        ErrorStateView(
                          message: error.toString(),
                          onRetry: () => _refresh(ref),
                        ),
                      ],
                    ),
                    data: (categories) {
                      if (categories.isEmpty) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 48),
                            EmptyStateView(
                              icon: PhosphorIconsRegular.tag,
                              title: 'Belum ada kategori',
                              description:
                                  'Tambahkan kategori untuk mengelompokkan produk.',
                              actionLabel: 'Tambah Kategori',
                              onAction: () =>
                                  _showCategoryBottomSheet(context, ref),
                            ),
                          ],
                        );
                      }

                      return ListView.separated(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          MediaQuery.paddingOf(context).bottom + 24,
                        ),
                        itemCount: categories.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final category = categories[index];
                          final count = products
                              .where(
                                (p) =>
                                    !p.isArchived && p.category == category.name,
                              )
                              .length;

                          return GungCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: const BoxDecoration(
                                    color: AppColors.cobaltSoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    PhosphorIconsRegular.tag,
                                    size: 18,
                                    color: AppColors.cobalt,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        category.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        '$count produk aktif · /${category.slug}',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                    ),
                                  ),
                                  onPressed: () => _showCategoryBottomSheet(
                                    context,
                                    ref,
                                    existing: category,
                                  ),
                                  icon: Icon(
                                    PhosphorIconsRegular.pencilSimple,
                                    size: 16,
                                  ),
                                  label: const Text('Ubah'),
                                ),
                                const SizedBox(width: 6),
                                IconButton(
                                  key: Key('category_delete_${category.id}'),
                                  tooltip: 'Hapus Kategori',
                                  onPressed: () => _confirmDeleteCategory(
                                    context,
                                    ref,
                                    category,
                                  ),
                                  icon: const Icon(
                                    PhosphorIconsRegular.trash,
                                    size: 18,
                                    color: AppColors.statusDanger,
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
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryFormBottomSheet extends StatefulWidget {
  const _CategoryFormBottomSheet({required this.initialName});

  final String initialName;

  @override
  State<_CategoryFormBottomSheet> createState() =>
      _CategoryFormBottomSheetState();
}

class _CategoryFormBottomSheetState extends State<_CategoryFormBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialName.isNotEmpty;

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          Text(
            isEdit ? 'Ubah Kategori' : 'Tambah Kategori',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 18),
          TextFormField(
            key: const Key('category_name_field'),
            controller: _controller,
            autofocus: true,
            decoration: const InputDecoration(
              labelText: 'Nama Kategori',
              hintText: 'Contoh: Monitor',
            ),
            validator: (value) {
              if ((value ?? '').trim().isEmpty) {
                return 'Nama kategori wajib diisi.';
              }
              return null;
            },
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const Key('category_save_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.activeBlack,
                  ),
                  onPressed: () {
                    if (_formKey.currentState?.validate() ?? false) {
                      Navigator.of(context).pop(_controller.text.trim());
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
