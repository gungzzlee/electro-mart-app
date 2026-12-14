import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/product_image.dart';
import '../../models/category.dart';
import '../../models/discount_campaign.dart';
import '../../models/product.dart';
import '../../models/voucher.dart';
import '../../repositories/repository_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import '../products/products_providers.dart';
import 'discounts_providers.dart';

enum _DiscountSectionMode {
  campaigns('Kampanye Diskon'),
  vouchers('Kode Voucher');

  const _DiscountSectionMode(this.label);
  final String label;
}

enum _DiscountFilterTab {
  active('Aktif'),
  scheduled('Terjadwal'),
  ended('Berakhir');

  const _DiscountFilterTab(this.label);
  final String label;
}

class DiscountsScreen extends ConsumerStatefulWidget {
  const DiscountsScreen({super.key});

  @override
  ConsumerState<DiscountsScreen> createState() => _DiscountsScreenState();
}

class _DiscountsScreenState extends ConsumerState<DiscountsScreen> {
  _DiscountSectionMode _mode = _DiscountSectionMode.campaigns;
  _DiscountFilterTab _tab = _DiscountFilterTab.active;
  bool _openingSheet = false;

  Future<void> _refresh() async {
    ref.invalidate(categoriesProvider);
    ref.invalidate(allProductsCountProvider);
    ref.invalidate(discountCampaignsProvider);
    ref.invalidate(vouchersProvider);
    await Future.wait([
      ref.read(discountCampaignsProvider.future),
      ref.read(vouchersProvider.future),
    ]);
  }

  Future<void> _openCreateVoucherSheet() async {
    final created = await showGungBottomSheet<Voucher>(
      context,
      builder: (_) => const _VoucherFormSheet(),
    );
    if (created != null && mounted) {
      showGungSnackBar(
        context,
        'Voucher ${created.code} berhasil dibuat.',
        type: GungSnackBarType.success,
      );
    }
  }

  Future<void> _broadcastCampaign(DiscountCampaign campaign) async {
    final title = 'Promo ${campaign.discountPercent}%: ${campaign.title}';
    final message = campaign.subtitle.isNotEmpty
        ? '${campaign.subtitle} Berlaku s.d. ${formatTanggalID(campaign.endsAt)}.'
        : 'Nikmati diskon ${campaign.discountPercent}% di GUNG MART hingga ${formatTanggalID(campaign.endsAt)}.';

    final confirmed = await showConfirmBottomSheet(
      context,
      title: 'Broadcast Notifikasi Promo?',
      message: 'Kirim notifikasi "$title" ke seluruh akun pelanggan aktif?',
      confirmLabel: 'Kirim Broadcast',
    );
    if (!confirmed) return;

    try {
      final count = await ref.read(discountActionsProvider).broadcastPromo(
            title: title,
            message: message,
          );
      if (mounted) {
        showGungSnackBar(
          context,
          'Notifikasi promo terkirim ke $count pelanggan aktif.',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal mengirim broadcast: $e',
          type: GungSnackBarType.error,
        );
      }
    }
  }

  Future<void> _openCreateSheet() async {
    if (_openingSheet) return;
    _openingSheet = true;
    try {
      final categories = await ref.read(categoriesProvider.future);
      final products = await ref.read(allProductsCountProvider.future);
      if (!mounted) return;

      final created = await showGungBottomSheet<DiscountCampaign>(
        context,
        builder: (_) => _DiscountFormSheet(
          categories: categories,
          products: products,
        ),
      );

      if (created != null && mounted) {
        showGungSnackBar(
          context,
          'Diskon "${created.title}" berhasil dijadwalkan.',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal memuat data diskon: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      _openingSheet = false;
    }
  }

  Future<void> _openEditSheet(DiscountCampaign campaign) async {
    if (_openingSheet) return;
    _openingSheet = true;
    try {
      final categories = await ref.read(categoriesProvider.future);
      final products = await ref.read(allProductsCountProvider.future);
      if (!mounted) return;

      final updated = await showGungBottomSheet<DiscountCampaign>(
        context,
        builder: (_) => _DiscountFormSheet(
          categories: categories,
          products: products,
          existingCampaign: campaign,
        ),
      );

      if (updated != null && mounted) {
        showGungSnackBar(
          context,
          'Diskon "${updated.title}" berhasil diperbarui.',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal membuka editor diskon: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      _openingSheet = false;
    }
  }

  Future<void> _toggleActive(DiscountCampaign campaign) async {
    final nextActive = !campaign.isActive;
    try {
      await ref
          .read(discountActionsProvider)
          .setActive(campaign.id, isActive: nextActive);
      if (mounted) {
        showGungSnackBar(
          context,
          nextActive
              ? 'Aturan diskon diaktifkan kembali.'
              : 'Aturan diskon dinonaktifkan.',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal memperbarui status: $e',
          type: GungSnackBarType.error,
        );
      }
    }
  }

  Future<void> _deleteCampaign(DiscountCampaign campaign) async {
    final confirmed = await showConfirmBottomSheet(
      context,
      title: 'Hapus Aturan Diskon?',
      message:
          'Aturan "${campaign.title}" (${campaign.discountPercent}%) akan dihapus permanen.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!confirmed) return;

    try {
      await ref.read(discountActionsProvider).deleteCampaign(campaign.id);
      if (mounted) {
        showGungSnackBar(
          context,
          'Aturan diskon dihapus.',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal menghapus diskon: $e',
          type: GungSnackBarType.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(discountRealtimeSyncProvider);
    final now = ref.watch(discountNowProvider);
    final campaignsAsync = ref.watch(discountCampaignsProvider);
    final allProducts =
        ref.watch(allProductsCountProvider).valueOrNull ?? const <Product>[];
    final productNames = {for (final p in allProducts) p.id: p.name};

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              GungPageHeader(
                title: 'Diskon & Jadwal',
                subtitle: 'Atur diskon terjadwal, kode voucher & broadcast promo',
                showBack: true,
                backButtonKey: const Key('discounts_back_button'),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: CapsuleSegmentedControl<_DiscountSectionMode>(
                  options: [
                    for (final m in _DiscountSectionMode.values)
                      SegmentOption(value: m, label: m.label),
                  ],
                  selectedValue: _mode,
                  onChanged: (next) => setState(() => _mode = next),
                ),
              ),
              Expanded(
                child: _mode == _DiscountSectionMode.vouchers
                    ? _VouchersTabBody(onRefresh: _refresh)
                    : RefreshIndicator(
                  color: AppColors.cobalt,
                  onRefresh: _refresh,
                  child: campaignsAsync.when(
                    loading: () => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 8),
                        LoadingStateView(message: 'Memuat jadwal diskon...'),
                      ],
                    ),
                    error: (error, _) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 64),
                        ErrorStateView(
                          message: error.toString(),
                          onRetry: _refresh,
                        ),
                      ],
                    ),
                    data: (campaigns) {
                      final activeList =
                          campaigns.where((c) => c.isActiveAt(now)).toList();
                      final scheduledList =
                          campaigns.where((c) => c.isScheduledAt(now)).toList();
                      final endedList =
                          campaigns.where((c) => c.isEndedAt(now)).toList();

                      final visible = switch (_tab) {
                        _DiscountFilterTab.active => activeList,
                        _DiscountFilterTab.scheduled => scheduledList,
                        _DiscountFilterTab.ended => endedList,
                      };

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          MediaQuery.paddingOf(context).bottom + 96,
                        ),
                        children: [
                          GungBlueGlassCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: const BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppColors.cobaltSoft,
                                  ),
                                  child: const Icon(
                                    PhosphorIconsRegular.clockCountdown,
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
                                        'Prioritas & Penjadwalan Otomatis',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w500,
                                            ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Diskon terbaru otomatis menggantikan diskon lama jika produk bertumpuk. Saat masa berlaku selesai, diskon otomatis hilang atau beralih ke jadwal berikutnya.',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          CapsuleSegmentedControl<_DiscountFilterTab>(
                            options: [
                              SegmentOption(
                                value: _DiscountFilterTab.active,
                                label: 'Aktif (${activeList.length})',
                              ),
                              SegmentOption(
                                value: _DiscountFilterTab.scheduled,
                                label: 'Terjadwal (${scheduledList.length})',
                              ),
                              SegmentOption(
                                value: _DiscountFilterTab.ended,
                                label: 'Selesai (${endedList.length})',
                              ),
                            ],
                            selectedValue: _tab,
                            onChanged: (next) => setState(() => _tab = next),
                          ),
                          const SizedBox(height: 14),
                          if (visible.isEmpty)
                            EmptyStateView(
                              icon: PhosphorIconsRegular.percent,
                              title: switch (_tab) {
                                _DiscountFilterTab.active =>
                                  'Tidak ada diskon aktif saat ini',
                                _DiscountFilterTab.scheduled =>
                                  'Belum ada diskon terjadwal',
                                _DiscountFilterTab.ended =>
                                  'Belum ada riwayat diskon selesai',
                              },
                              description:
                                  'Tekan tombol Tambah Diskon untuk membuat promo bersama, per kategori, atau individual.',
                            )
                          else
                            for (var i = 0; i < visible.length; i++) ...[
                              if (i > 0) const SizedBox(height: 10),
                              _DiscountCampaignCard(
                                campaign: visible[i],
                                productName: visible[i].productId != null
                                    ? productNames[visible[i].productId]
                                    : null,
                                now: now,
                                onEdit: () => _openEditSheet(visible[i]),
                                onToggleActive: () =>
                                    _toggleActive(visible[i]),
                                onDelete: () => _deleteCampaign(visible[i]),
                                onBroadcast: () =>
                                    _broadcastCampaign(visible[i]),
                              ),
                            ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('discounts_add_fab'),
        backgroundColor: AppColors.cobalt,
        foregroundColor: Colors.white,
        onPressed: _mode == _DiscountSectionMode.vouchers
            ? _openCreateVoucherSheet
            : _openCreateSheet,
        icon: const Icon(PhosphorIconsRegular.plus, size: 18),
        label: Text(
          _mode == _DiscountSectionMode.vouchers
              ? 'Tambah Voucher'
              : 'Tambah Diskon',
        ),
      ),
    );
  }
}

class _DiscountCampaignCard extends StatelessWidget {
  const _DiscountCampaignCard({
    required this.campaign,
    required this.now,
    required this.onEdit,
    required this.onToggleActive,
    required this.onDelete,
    required this.onBroadcast,
    this.productName,
  });

  final DiscountCampaign campaign;
  final String? productName;
  final DateTime now;
  final VoidCallback onEdit;
  final VoidCallback onToggleActive;
  final VoidCallback onDelete;
  final VoidCallback onBroadcast;

  @override
  Widget build(BuildContext context) {
    final isActive = campaign.isActiveAt(now);
    final isScheduled = campaign.isScheduledAt(now);

    final (statusLabel, statusBg, statusText) = isActive
        ? (
            'Aktif Sekarang',
            AppColors.statusSuccessBg,
            AppColors.statusSuccess,
          )
        : isScheduled
            ? (
                'Terjadwal',
                AppColors.statusActiveBg,
                AppColors.statusActive,
              )
            : (
                campaign.isActive ? 'Berakhir' : 'Nonaktif',
                AppColors.surfaceSubtle,
                AppColors.textSecondary,
              );

    final targetLabel = switch (campaign.scope) {
      DiscountScope.all => 'Semua Produk',
      DiscountScope.category =>
        'Kategori: ${campaign.categoryName ?? '-'}',
      DiscountScope.product =>
        'Produk: ${productName ?? 'Produk Terpilih'}',
    };

    return GungBlueGlassCard(
      padding: const EdgeInsets.all(14),
      dimmed: !isActive && !isScheduled,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.statusDangerBg,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.statusDangerBorder),
                      ),
                      child: Text(
                        '-${campaign.discountPercent}%',
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: AppColors.statusDanger,
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        statusLabel,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: statusText,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: Key('discount_edit_${campaign.id}'),
                visualDensity: VisualDensity.compact,
                tooltip: 'Edit / Perpanjang',
                icon: const Icon(
                  PhosphorIconsRegular.pencilSimple,
                  size: 19,
                  color: AppColors.cobalt,
                ),
                onPressed: onEdit,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: campaign.isActive ? 'Nonaktifkan' : 'Aktifkan',
                icon: Icon(
                  campaign.isActive
                      ? PhosphorIconsRegular.pauseCircle
                      : PhosphorIconsRegular.playCircle,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
                onPressed: onToggleActive,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Hapus',
                icon: const Icon(
                  PhosphorIconsRegular.trash,
                  size: 19,
                  color: AppColors.statusDanger,
                ),
                onPressed: onDelete,
              ),
            ],
          ),
          if (campaign.bannerUrl != null &&
              campaign.bannerUrl!.isNotEmpty) ...[
            const SizedBox(height: 8),
            ProductImage(
              source: campaign.bannerUrl!,
              width: double.infinity,
              height: 92,
              borderRadius: 12,
              cacheWidth: 640,
            ),
          ],
          const SizedBox(height: 6),
          Text(
            campaign.title,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          if (campaign.subtitle.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              campaign.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
          const SizedBox(height: 4),
          Text(
            '${campaign.scope.label} · $targetLabel · Tema: ${campaign.theme.label}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.cobalt,
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            decoration: BoxDecoration(
              color: isActive
                  ? AppColors.statusDangerBg.withValues(alpha: 0.72)
                  : isScheduled
                      ? AppColors.cobaltSoft
                      : Colors.white.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isActive
                    ? AppColors.statusDangerBorder
                    : isScheduled
                        ? AppColors.cobaltBorder
                        : Colors.white,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isActive
                          ? PhosphorIconsRegular.timer
                          : isScheduled
                              ? PhosphorIconsRegular.clockCountdown
                              : PhosphorIconsRegular.calendar,
                      size: 15,
                      color: isActive
                          ? AppColors.statusDanger
                          : isScheduled
                              ? AppColors.cobalt
                              : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        isActive
                            ? 'Berakhir dalam ${formatCountdownDuration(campaign.endsAt.difference(now))}'
                            : isScheduled
                                ? 'Mulai dalam ${formatCountdownDuration(campaign.startsAt.difference(now))}'
                                : (campaign.isActive
                                    ? 'Periode diskon telah berakhir'
                                    : 'Dinonaktifkan oleh admin'),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: isActive
                                  ? AppColors.statusDanger
                                  : isScheduled
                                      ? AppColors.cobalt
                                      : AppColors.textSecondary,
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ),
                    if (isActive || isScheduled)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          isActive
                              ? 's.d. ${formatJamID(campaign.endsAt)}'
                              : 'Durasi ${formatCountdownDuration(campaign.endsAt.difference(campaign.startsAt), compact: true)}',
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${formatTanggalID(campaign.startsAt)}  →  ${formatTanggalID(campaign.endsAt)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        color: AppColors.textSecondary,
                      ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onBroadcast,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.cobalt,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              icon: const Icon(PhosphorIconsRegular.megaphone, size: 15),
              label: const Text(
                'Broadcast Promo ke Pelanggan',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiscountFormSheet extends ConsumerStatefulWidget {
  const _DiscountFormSheet({
    required this.categories,
    required this.products,
    this.existingCampaign,
  });

  final List<ProductCategoryItem> categories;
  final List<Product> products;
  final DiscountCampaign? existingCampaign;

  @override
  ConsumerState<_DiscountFormSheet> createState() => _DiscountFormSheetState();
}

class _DiscountFormSheetState extends ConsumerState<_DiscountFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _subtitleController = TextEditingController();
  final _percentController = TextEditingController(text: '20');

  DiscountScope _scope = DiscountScope.all;
  DiscountBannerTheme _theme = DiscountBannerTheme.cobalt;
  ProductCategoryItem? _selectedCategory;
  Product? _selectedProduct;
  String? _bannerPath;

  late DateTime _startsAt;
  late DateTime _endsAt;
  int _selectedStartDelayHours = 0;
  int _selectedDurationHours = 24;
  bool _broadcastToCustomers = false;
  bool _isSaving = false;

  bool get _isEditing => widget.existingCampaign != null;

  @override
  void initState() {
    super.initState();
    final activeProducts =
        widget.products.where((p) => !p.isArchived).toList();
    if (widget.categories.isNotEmpty) {
      _selectedCategory = widget.categories.first;
    }
    if (activeProducts.isNotEmpty) {
      _selectedProduct = activeProducts.first;
    }
    final existing = widget.existingCampaign;
    if (existing != null) {
      _titleController.text = existing.title;
      _subtitleController.text = existing.subtitle;
      _percentController.text = '${existing.discountPercent}';
      _scope = existing.scope;
      _theme = existing.theme;
      _bannerPath = existing.bannerUrl;
      _startsAt = existing.startsAt.toLocal();
      _endsAt = existing.endsAt.toLocal();
      _selectedStartDelayHours = -1;
      _selectedDurationHours = -1;
      if (existing.categoryId != null || existing.categoryName != null) {
        final foundCat = widget.categories.where(
          (c) =>
              c.id == existing.categoryId ||
              c.name.toLowerCase() ==
                  (existing.categoryName ?? '').toLowerCase(),
        );
        if (foundCat.isNotEmpty) _selectedCategory = foundCat.first;
      }
      if (existing.productId != null) {
        final foundProd = widget.products.where((p) => p.id == existing.productId);
        if (foundProd.isNotEmpty) _selectedProduct = foundProd.first;
      }
    } else {
      final now = DateTime.now();
      _startsAt = now;
      _endsAt = now.add(const Duration(hours: 24));
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _percentController.dispose();
    super.dispose();
  }

  void _extendEndByHours(int hours) {
    final now = DateTime.now();
    final base = _endsAt.isAfter(now) ? _endsAt : now;
    setState(() {
      _selectedDurationHours = -1;
      _endsAt = base.add(Duration(hours: hours));
    });
  }

  Future<void> _pickBannerImage() async {
    try {
      final picked =
          await ref.read(mediaPickerServiceProvider).pickGalleryImages();
      if (picked.isNotEmpty && mounted) {
        setState(() => _bannerPath = picked.first);
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal memilih foto banner: $e',
          type: GungSnackBarType.error,
        );
      }
    }
  }

  void _applyStartOffsetHours(int hours) {
    final base = DateTime.now().add(Duration(hours: hours));
    setState(() {
      _selectedStartDelayHours = hours;
      _startsAt = base;
      if (_selectedDurationHours > 0) {
        _endsAt = base.add(Duration(hours: _selectedDurationHours));
      } else if (!_endsAt.isAfter(_startsAt)) {
        _endsAt = _startsAt.add(const Duration(hours: 24));
      }
    });
  }

  void _applyDurationHours(int hours) {
    setState(() {
      _selectedDurationHours = hours;
      _endsAt = _startsAt.add(Duration(hours: hours));
    });
  }

  Future<void> _pickCustomDateTime({required bool isStart}) async {
    final initial = isStart ? _startsAt : _endsAt;
    final now = DateTime.now();
    final minDate = now.subtract(const Duration(days: 1));
    final firstDate = initial.isBefore(minDate)
        ? initial.subtract(const Duration(days: 1))
        : minDate;
    final maxDate = now.add(const Duration(days: 365));
    final lastDate =
        initial.isAfter(maxDate) ? initial.add(const Duration(days: 30)) : maxDate;
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (pickedTime == null || !mounted) return;

    final combined = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    setState(() {
      if (isStart) {
        _selectedStartDelayHours = -1;
        _startsAt = combined;
        if (!_endsAt.isAfter(_startsAt)) {
          _endsAt = _startsAt.add(const Duration(hours: 24));
        }
      } else {
        _selectedDurationHours = -1;
        _endsAt = combined;
      }
    });
  }

  String _autoTitle(int percent) {
    switch (_scope) {
      case DiscountScope.all:
        return 'Diskon Bersama $percent%';
      case DiscountScope.category:
        return 'Diskon ${_selectedCategory?.name ?? 'Kategori'} $percent%';
      case DiscountScope.product:
        return 'Diskon ${_selectedProduct?.name ?? 'Produk'} $percent%';
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_scope == DiscountScope.category && _selectedCategory == null) {
      showGungSnackBar(
        context,
        'Pilih kategori produk terlebih dahulu.',
        type: GungSnackBarType.error,
      );
      return;
    }
    if (_scope == DiscountScope.product && _selectedProduct == null) {
      showGungSnackBar(
        context,
        'Pilih produk terlebih dahulu.',
        type: GungSnackBarType.error,
      );
      return;
    }
    if (!_endsAt.isAfter(_startsAt)) {
      showGungSnackBar(
        context,
        'Waktu berakhir harus lebih lambat dari waktu mulai.',
        type: GungSnackBarType.error,
      );
      return;
    }

    final percent = int.parse(_percentController.text.trim());
    final title = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : _autoTitle(percent);

    setState(() => _isSaving = true);
    try {
      final actions = ref.read(discountActionsProvider);
      String? resolvedBannerUrl;
      if ((_bannerPath ?? '').trim().isNotEmpty) {
        resolvedBannerUrl = await actions.uploadBannerImage(_bannerPath!.trim());
      }
      final input = DiscountInput(
        title: title,
        subtitle: _subtitleController.text.trim(),
        bannerUrl: resolvedBannerUrl,
        theme: _theme,
        scope: _scope,
        categoryId: _selectedCategory?.id,
        categoryName: _selectedCategory?.name,
        productId: _selectedProduct?.id,
        discountPercent: percent,
        startsAt: _startsAt,
        endsAt: _endsAt,
      );
      final saved = _isEditing
          ? await actions.updateCampaign(widget.existingCampaign!.id, input)
          : await actions.createCampaign(input);
      if (_broadcastToCustomers && saved.isActive) {
        try {
          await actions.broadcastPromo(
            title: 'Promo ${saved.discountPercent}%: ${saved.title}',
            message: saved.subtitle.isNotEmpty
                ? '${saved.subtitle} Berlaku s.d. ${formatTanggalID(saved.endsAt)}.'
                : 'Nikmati promo diskon ${saved.discountPercent}% di GUNG MART hingga ${formatTanggalID(saved.endsAt)}.',
          );
        } catch (_) {}
      }
      if (mounted) {
        Navigator.of(context).pop(saved);
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal menyimpan diskon: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  List<Product> _buildSelectableProducts() {
    final list = widget.products.where((p) => !p.isArchived).toList();
    final selected = _selectedProduct;
    if (selected != null && list.every((p) => p.id != selected.id)) {
      list.insert(0, selected);
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final selectableProducts = _buildSelectableProducts();

    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _isEditing
                ? 'Edit & Perpanjang Diskon'
                : 'Buat Aturan Diskon Baru',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            _isEditing
                ? 'Ubah detail promo, tema banner web, foto banner, atau perpanjang waktu berlaku.'
                : 'Pilih cakupan diskon, persentase, tema web, foto banner, dan jadwal berlaku.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),

          Text('Cakupan Diskon', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final scope in DiscountScope.values)
                FilterCapsuleChip(
                  label: scope.label,
                  selected: _scope == scope,
                  onTap: () => setState(() => _scope = scope),
                ),
            ],
          ),

          if (_scope == DiscountScope.category) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: const Key('discount_category_dropdown'),
              initialValue: _selectedCategory?.id,
              decoration: const InputDecoration(
                labelText: 'Kategori Produk',
              ),
              items: [
                for (final cat in widget.categories)
                  DropdownMenuItem<String>(
                    value: cat.id,
                    child: Text(cat.name),
                  ),
              ],
              onChanged: (id) {
                setState(() {
                  _selectedCategory = widget.categories
                      .where((c) => c.id == id)
                      .firstOrNull;
                });
              },
            ),
          ],

          if (_scope == DiscountScope.product) ...[
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: const Key('discount_product_dropdown'),
              initialValue: _selectedProduct?.id,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Pilih Produk',
              ),
              items: [
                for (final prod in selectableProducts)
                  DropdownMenuItem<String>(
                    value: prod.id,
                    child: Text(
                      prod.isArchived
                          ? '${prod.name} (Diarsipkan · ${formatRupiah(prod.price)})'
                          : '${prod.name} (${formatRupiah(prod.price)})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (id) {
                setState(() {
                  _selectedProduct =
                      selectableProducts.where((p) => p.id == id).firstOrNull;
                });
              },
            ),
          ],

          const SizedBox(height: 14),
          TextFormField(
            key: const Key('discount_percent_field'),
            controller: _percentController,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Persentase Diskon (%)',
              hintText: 'Contoh: 20',
              suffixText: '%',
            ),
            validator: (value) {
              final parsed = int.tryParse((value ?? '').trim());
              if (parsed == null || parsed < 1 || parsed > 95) {
                return 'Masukkan persentase diskon 1% - 95%.';
              }
              return null;
            },
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final pct in const [10, 20, 30, 50])
                ActionChip(
                  label: Text('$pct%'),
                  onPressed: () {
                    setState(() => _percentController.text = '$pct');
                  },
                ),
            ],
          ),

          const SizedBox(height: 14),
          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: 'Nama Promo (Mis. Diskon Hari Raya 30%)',
              hintText: 'Kosongkan untuk isi otomatis',
            ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _subtitleController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Keterangan Promo di Web (Opsional)',
              hintText: 'Mis. Spesial Hari Raya! Potongan terbatas untuk semua kategori',
            ),
          ),

          const SizedBox(height: 14),
          Text(
            'Tema Notif & Banner di Web',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final theme in DiscountBannerTheme.values)
                FilterCapsuleChip(
                  label: theme.label,
                  selected: _theme == theme,
                  onTap: () => setState(() => _theme = theme),
                ),
            ],
          ),

          const SizedBox(height: 14),
          Text(
            'Foto Banner Promo (Opsional)',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          if (_bannerPath != null && _bannerPath!.isNotEmpty) ...[
            Stack(
              children: [
                ProductImage(
                  source: _bannerPath!,
                  width: double.infinity,
                  height: 112,
                  borderRadius: 14,
                  cacheWidth: 720,
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: CircleIconButton(
                    icon: PhosphorIconsRegular.trash,
                    tooltip: 'Hapus foto banner',
                    onPressed: () => setState(() => _bannerPath = null),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          OutlinedButton.icon(
            onPressed: _isSaving ? null : _pickBannerImage,
            icon: const Icon(PhosphorIconsRegular.image, size: 18),
            label: Text(
              _bannerPath != null && _bannerPath!.isNotEmpty
                  ? 'Ganti Foto Banner'
                  : 'Unggah Foto Banner Promo',
            ),
          ),

          const SizedBox(height: 12),
          Text(
            'Mulai Berlaku',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterCapsuleChip(
                label: 'Sekarang',
                selected: _selectedStartDelayHours == 0,
                onTap: () => _applyStartOffsetHours(0),
              ),
              FilterCapsuleChip(
                label: '1 Jam Lagi',
                selected: _selectedStartDelayHours == 1,
                onTap: () => _applyStartOffsetHours(1),
              ),
              FilterCapsuleChip(
                label: '24 Jam Lagi',
                selected: _selectedStartDelayHours == 24,
                onTap: () => _applyStartOffsetHours(24),
              ),
              FilterCapsuleChip(
                label: 'Pilih Tanggal',
                selected: _selectedStartDelayHours == -1,
                onTap: () => _pickCustomDateTime(isStart: true),
              ),
            ],
          ),

          const SizedBox(height: 14),
          Text(
            'Tenggat / Durasi Diskon',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final entry in const [
                (1, '1 Jam'),
                (6, '6 Jam'),
                (24, '24 Jam'),
                (48, '2 Hari'),
                (96, '4 Hari'),
                (168, '7 Hari'),
              ])
                FilterCapsuleChip(
                  label: entry.$2,
                  selected: _selectedDurationHours == entry.$1,
                  onTap: () => _applyDurationHours(entry.$1),
                ),
              FilterCapsuleChip(
                label: 'Pilih Selesai',
                selected: _selectedDurationHours == -1,
                onTap: () => _pickCustomDateTime(isStart: false),
              ),
            ],
          ),

          if (_isEditing) ...[
            const SizedBox(height: 12),
            Text(
              'Perpanjang Waktu Cepat',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final ext in const [
                  (1, '+1 Jam'),
                  (6, '+6 Jam'),
                  (24, '+24 Jam'),
                  (72, '+3 Hari'),
                ])
                  ActionChip(
                    label: Text(ext.$2),
                    onPressed: () => _extendEndByHours(ext.$1),
                  ),
              ],
            ),
          ],

          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.cobaltSoft.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white),
            ),
            child: Text(
              'Jadwal aktif: ${formatTanggalID(_startsAt)} s.d. ${formatTanggalID(_endsAt)}',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.cobalt,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),

          const SizedBox(height: 8),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            activeTrackColor: AppColors.cobalt,
            value: _broadcastToCustomers,
            onChanged: (val) => setState(() => _broadcastToCustomers = val),
            title: Text(
              'Kirim broadcast notifikasi promo',
              style: Theme.of(context).textTheme.labelLarge,
            ),
            subtitle: Text(
              'Kirim notifikasi ke semua akun pelanggan aktif setelah disimpan.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),

          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _isSaving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  key: const Key('discount_submit_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.cobalt,
                  ),
                  onPressed: _isSaving ? null : _submit,
                  child: Text(_isSaving ? 'Menyimpan...' : 'Simpan Diskon'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}


class _VouchersTabBody extends ConsumerWidget {
  const _VouchersTabBody({required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vouchersAsync = ref.watch(vouchersProvider);

    return RefreshIndicator(
      color: AppColors.cobalt,
      onRefresh: onRefresh,
      child: vouchersAsync.when(
        loading: () => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 8),
            LoadingStateView(message: 'Memuat kode voucher...'),
          ],
        ),
        error: (error, _) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 64),
            ErrorStateView(
              message: error.toString(),
              onRetry: onRefresh,
            ),
          ],
        ),
        data: (vouchers) {
          if (vouchers.isEmpty) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 40, 16, 96),
              children: const [
                EmptyStateView(
                  icon: PhosphorIconsRegular.ticket,
                  title: 'Belum ada kode voucher',
                  description:
                      'Ketuk Tambah Voucher untuk membuat kupon nominal, persen, atau gratis ongkir.',
                ),
              ],
            );
          }

          final now = DateTime.now();
          return ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              16,
              4,
              16,
              MediaQuery.paddingOf(context).bottom + 96,
            ),
            itemCount: vouchers.length,
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final v = vouchers[index];
              final expired = v.isExpiredAt(now);
              final benefitText = switch (v.discountType) {
                VoucherDiscountType.fixed =>
                  'Potongan ${formatRupiah(v.discountValue)}',
                VoucherDiscountType.percent =>
                  'Diskon ${v.discountValue}%${v.maxDiscount != null ? ' (maks ${formatRupiah(v.maxDiscount!)})' : ''}',
                VoucherDiscountType.freeShipping =>
                  'Gratis Ongkir s.d. ${formatRupiah(v.discountValue)}',
              };

              return GungCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.cobalt,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  v.code,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: v.isActive && !expired
                                      ? AppColors.statusSuccessBg
                                      : AppColors.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  expired
                                      ? 'Kedaluwarsa'
                                      : (v.isActive ? 'Aktif' : 'Nonaktif'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: v.isActive && !expired
                                            ? AppColors.statusSuccess
                                            : AppColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Edit Voucher',
                          icon: const Icon(
                            PhosphorIconsRegular.pencilSimple,
                            size: 18,
                            color: AppColors.cobalt,
                          ),
                          onPressed: () async {
                            final updated = await showGungBottomSheet<Voucher>(
                              context,
                              builder: (_) => _VoucherFormSheet(
                                existingVoucher: v,
                              ),
                            );
                            if (updated != null && context.mounted) {
                              showGungSnackBar(
                                context,
                                'Voucher ${updated.code} berhasil diperbarui.',
                                type: GungSnackBarType.success,
                              );
                            }
                          },
                        ),
                        IconButton(
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          tooltip: v.isActive ? 'Nonaktifkan' : 'Aktifkan',
                          icon: Icon(
                            v.isActive
                                ? PhosphorIconsRegular.pauseCircle
                                : PhosphorIconsRegular.playCircle,
                            size: 19,
                            color: AppColors.textSecondary,
                          ),
                          onPressed: () async {
                            try {
                              await ref.read(voucherActionsProvider).setActive(
                                    v.id,
                                    isActive: !v.isActive,
                                  );
                              if (context.mounted) {
                                showGungSnackBar(
                                  context,
                                  !v.isActive
                                      ? 'Voucher ${v.code} diaktifkan.'
                                      : 'Voucher ${v.code} dinonaktifkan.',
                                  type: GungSnackBarType.success,
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                showGungSnackBar(
                                  context,
                                  'Gagal memperbarui status voucher: $e',
                                  type: GungSnackBarType.error,
                                );
                              }
                            }
                          },
                        ),
                        IconButton(
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          padding: EdgeInsets.zero,
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Hapus Voucher',
                          icon: const Icon(
                            PhosphorIconsRegular.trash,
                            size: 18,
                            color: AppColors.statusDanger,
                          ),
                          onPressed: () async {
                            final ok = await showConfirmBottomSheet(
                              context,
                              title: 'Hapus Voucher ${v.code}?',
                              message:
                                  'Voucher yang dihapus tidak bisa lagi dipakai pelanggan di checkout.',
                              confirmLabel: 'Hapus',
                              isDestructive: true,
                            );
                            if (!ok) return;
                            try {
                              await ref
                                  .read(voucherActionsProvider)
                                  .deleteVoucher(v.id);
                              if (context.mounted) {
                                showGungSnackBar(
                                  context,
                                  'Voucher ${v.code} berhasil dihapus.',
                                  type: GungSnackBarType.success,
                                );
                              }
                            } catch (e) {
                              if (context.mounted) {
                                showGungSnackBar(
                                  context,
                                  'Gagal menghapus voucher: $e',
                                  type: GungSnackBarType.error,
                                );
                              }
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      v.title,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (v.description.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        v.description,
                        style: Theme.of(context).textTheme.bodySmall,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 2),
                    Text(
                      '$benefitText · Min. belanja ${formatRupiah(v.minSubtotal)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.cobalt,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Terpakai: ${v.usedCount}${v.quota != null ? ' / ${v.quota}' : ''} · Berlaku s.d. ${formatTanggalID(v.endsAt)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _VoucherFormSheet extends ConsumerStatefulWidget {
  const _VoucherFormSheet({this.existingVoucher});

  final Voucher? existingVoucher;

  @override
  ConsumerState<_VoucherFormSheet> createState() => _VoucherFormSheetState();
}

class _VoucherFormSheetState extends ConsumerState<_VoucherFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _valueCtrl = TextEditingController(text: '50000');
  final _maxDiscountCtrl = TextEditingController(text: '150000');
  final _minSubtotalCtrl = TextEditingController(text: '500000');
  final _quotaCtrl = TextEditingController(text: '100');

  VoucherDiscountType _type = VoucherDiscountType.fixed;
  late DateTime _startsAt;
  late DateTime _endsAt;
  bool _isActive = true;
  bool _saving = false;

  bool get _isEditing => widget.existingVoucher != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingVoucher;
    if (existing != null) {
      _codeCtrl.text = existing.code;
      _titleCtrl.text = existing.title;
      _descriptionCtrl.text = existing.description;
      _type = existing.discountType;
      _valueCtrl.text = '${existing.discountValue}';
      _maxDiscountCtrl.text =
          existing.maxDiscount != null ? '${existing.maxDiscount}' : '';
      _minSubtotalCtrl.text = '${existing.minSubtotal}';
      _quotaCtrl.text = existing.quota != null ? '${existing.quota}' : '';
      _startsAt = existing.startsAt.toLocal();
      _endsAt = existing.endsAt.toLocal();
      _isActive = existing.isActive;
    } else {
      final now = DateTime.now();
      _startsAt = now;
      _endsAt = now.add(const Duration(days: 30));
    }
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _titleCtrl.dispose();
    _descriptionCtrl.dispose();
    _valueCtrl.dispose();
    _maxDiscountCtrl.dispose();
    _minSubtotalCtrl.dispose();
    _quotaCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startsAt : _endsAt;
    final now = DateTime.now();
    final minDate = now.subtract(const Duration(days: 1));
    final firstDate = initial.isBefore(minDate)
        ? initial.subtract(const Duration(days: 1))
        : minDate;
    final maxDate = now.add(const Duration(days: 730));
    final lastDate =
        initial.isAfter(maxDate) ? initial.add(const Duration(days: 30)) : maxDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: firstDate,
      lastDate: lastDate,
    );
    if (picked == null || !mounted) return;
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (pickedTime == null || !mounted) return;

    final combined = DateTime(
      picked.year,
      picked.month,
      picked.day,
      pickedTime.hour,
      pickedTime.minute,
    );
    setState(() {
      if (isStart) {
        _startsAt = combined;
        if (!_endsAt.isAfter(_startsAt)) {
          _endsAt = _startsAt.add(const Duration(days: 7));
        }
      } else {
        _endsAt = combined;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate() || _saving) return;
    final val = int.tryParse(_valueCtrl.text.trim()) ?? 0;
    final minSub = int.tryParse(_minSubtotalCtrl.text.trim()) ?? 0;
    final quota = int.tryParse(_quotaCtrl.text.trim());
    final maxDisc = int.tryParse(_maxDiscountCtrl.text.trim());
    if (val <= 0) {
      showGungSnackBar(
        context,
        'Nilai potongan voucher harus lebih dari 0.',
        type: GungSnackBarType.error,
      );
      return;
    }
    if (_type == VoucherDiscountType.percent && val > 100) {
      showGungSnackBar(
        context,
        'Persentase voucher tidak boleh lebih dari 100%.',
        type: GungSnackBarType.error,
      );
      return;
    }
    if (!_endsAt.isAfter(_startsAt)) {
      showGungSnackBar(
        context,
        'Waktu berakhir voucher harus setelah waktu mulai.',
        type: GungSnackBarType.error,
      );
      return;
    }

    final input = VoucherInput(
      code: _codeCtrl.text.trim().toUpperCase(),
      title: _titleCtrl.text.trim(),
      description: _descriptionCtrl.text.trim(),
      discountType: _type,
      discountValue: val,
      maxDiscount: _type == VoucherDiscountType.percent &&
              maxDisc != null &&
              maxDisc > 0
          ? maxDisc
          : null,
      minSubtotal: minSub,
      quota: quota != null && quota > 0 ? quota : null,
      startsAt: _startsAt,
      endsAt: _endsAt,
      isActive: _isActive,
    );

    setState(() => _saving = true);
    try {
      final saved = _isEditing
          ? await ref
              .read(voucherActionsProvider)
              .updateVoucher(widget.existingVoucher!.id, input)
          : await ref.read(voucherActionsProvider).createVoucher(input);
      if (mounted) Navigator.of(context).pop(saved);
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          _isEditing
              ? 'Gagal memperbarui voucher: $e'
              : 'Gagal membuat voucher: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _isEditing
                ? 'Edit Voucher ${widget.existingVoucher!.code}'
                : 'Buat Kode Voucher Baru',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _codeCtrl,
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
              labelText: 'Kode Voucher',
              hintText: 'Contoh: HEMAT100K',
            ),
            validator: (v) =>
                (v ?? '').trim().length < 3 ? 'Minimal 3 karakter' : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _titleCtrl,
            decoration: const InputDecoration(
              labelText: 'Nama Promo Voucher',
              hintText: 'Contoh: Cashback Akhir Tahun Rp 100.000',
            ),
            validator: (v) =>
                (v ?? '').trim().isEmpty ? 'Wajib diisi' : null,
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _descriptionCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Deskripsi / Syarat Singkat (Opsional)',
              hintText: 'Contoh: Berlaku untuk pembelian laptop & aksesoris.',
            ),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<VoucherDiscountType>(
            initialValue: _type,
            decoration: const InputDecoration(labelText: 'Tipe Potongan'),
            items: [
              for (final t in VoucherDiscountType.values)
                DropdownMenuItem(value: t, child: Text(t.label)),
            ],
            onChanged: (next) {
              if (next != null) setState(() => _type = next);
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _valueCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: _type == VoucherDiscountType.percent
                        ? 'Persen (%)'
                        : 'Nominal (Rp)',
                  ),
                  validator: (v) {
                    final parsed = int.tryParse((v ?? '').trim());
                    if (parsed == null || parsed <= 0) {
                      return 'Harus > 0';
                    }
                    if (_type == VoucherDiscountType.percent && parsed > 100) {
                      return 'Maksimal 100%';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextFormField(
                  controller: _minSubtotalCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Min. Belanja'),
                  validator: (v) {
                    final raw = (v ?? '').trim();
                    if (raw.isEmpty) return 'Wajib diisi';
                    final parsed = int.tryParse(raw);
                    if (parsed == null || parsed < 0) {
                      return 'Angka tidak valid';
                    }
                    return null;
                  },
                ),
              ),
            ],
          ),
          if (_type == VoucherDiscountType.percent) ...[
            const SizedBox(height: 10),
            TextFormField(
              controller: _maxDiscountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Maks. Potongan (Rp, kosongkan jika tanpa batas)',
                hintText: '150000',
              ),
              validator: (v) {
                final raw = (v ?? '').trim();
                if (raw.isEmpty) return null;
                final parsed = int.tryParse(raw);
                if (parsed == null || parsed <= 0) {
                  return 'Harus > 0 atau kosong';
                }
                return null;
              },
            ),
          ],
          const SizedBox(height: 10),
          TextFormField(
            controller: _quotaCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
              labelText: 'Kuota Pemakaian (kosong = tak terbatas)',
            ),
            validator: (v) {
              final raw = (v ?? '').trim();
              if (raw.isEmpty) return null;
              final parsed = int.tryParse(raw);
              if (parsed == null || parsed <= 0) {
                return 'Harus > 0';
              }
              return null;
            },
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : () => _pickDate(isStart: true),
                  icon: const Icon(PhosphorIconsRegular.calendar, size: 16),
                  label: Text(
                    'Mulai\n${formatTanggalSingkatID(_startsAt)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _saving ? null : () => _pickDate(isStart: false),
                  icon: const Icon(PhosphorIconsRegular.calendarCheck, size: 16),
                  label: Text(
                    'Berakhir\n${formatTanggalSingkatID(_endsAt)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final days in const [7, 30, 90])
                ActionChip(
                  label: Text('+$days Hari'),
                  onPressed: _saving
                      ? null
                      : () => setState(
                            () => _endsAt = _startsAt.add(Duration(days: days)),
                          ),
                ),
            ],
          ),
          if (_isEditing) ...[
            const SizedBox(height: 6),
            SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              activeTrackColor: AppColors.cobalt,
              title: const Text('Status Voucher Aktif', style: TextStyle(fontSize: 14)),
              value: _isActive,
              onChanged: (v) => setState(() => _isActive = v),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _saving ? null : () => Navigator.of(context).pop(),
                  child: const Text('Batal'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.cobalt),
                  onPressed: _saving ? null : _submit,
                  child: Text(
                    _saving
                        ? 'Menyimpan...'
                        : (_isEditing ? 'Simpan Perubahan' : 'Simpan Voucher'),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
