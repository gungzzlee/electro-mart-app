import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/discount_calculator.dart';
import '../../core/formatters.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/product_image.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/discount_campaign.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import '../discounts/discounts_providers.dart';
import '../orders/orders_providers.dart';
import 'products_providers.dart';

class ProductsListScreen extends ConsumerStatefulWidget {
  const ProductsListScreen({super.key});

  @override
  ConsumerState<ProductsListScreen> createState() => _ProductsListScreenState();
}

class _ProductsListScreenState extends ConsumerState<ProductsListScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(productSearchQueryProvider);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(categoriesProvider);
    ref.invalidate(allProductsCountProvider);
    ref.invalidate(allOrdersProvider);
    ref.invalidate(discountCampaignsProvider);
    ref.invalidate(productsListProvider);
    await ref.read(productsListProvider.future);
  }

  Future<void> _showFilterSheet(
    List<String> categoryOptions,
    String selectedCategory,
    bool showArchived,
  ) async {
    await showGungBottomSheet<void>(
      context,
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            Text(
              'Filter Produk',
              style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              'Kategori & Status',
              style: Theme.of(sheetContext).textTheme.labelLarge,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              children: [
                for (final cat in categoryOptions)
                  FilterCapsuleChip(
                    label: cat,
                    selected: !showArchived && selectedCategory == cat,
                    onTap: () {
                      ref.read(productShowArchivedProvider.notifier).state =
                          false;
                      ref.read(productCategoryFilterProvider.notifier).state =
                          cat;
                      Navigator.of(sheetContext).pop();
                    },
                  ),
                FilterCapsuleChip(
                  label: 'Diarsipkan',
                  selected: showArchived,
                  onTap: () {
                    ref.read(productShowArchivedProvider.notifier).state = true;
                    Navigator.of(sheetContext).pop();
                  },
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(discountRealtimeSyncProvider);
    final searchQuery = ref.watch(productSearchQueryProvider);
    final selectedCategory = ref.watch(productCategoryFilterProvider);
    final showArchived = ref.watch(productShowArchivedProvider);
    final segment = ref.watch(productSegmentProvider);
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const [];
    final discounts =
        ref.watch(discountCampaignsProvider).valueOrNull ??
            const <DiscountCampaign>[];
    final allProducts =
        ref.watch(allProductsCountProvider).valueOrNull ?? const [];
    final allOrders = ref.watch(allOrdersProvider).valueOrNull ?? const [];
    final productsAsync = ref.watch(productsListProvider);

    final categoryOptions = <String>[
      'Semua',
      ...categories.map((c) => c.name),
    ];

    final salesMetrics = _computeSalesMetrics(allProducts, allOrders);

    return CobaltAmbientBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            GungPageHeader(
              title: 'Produk',
              subtitle: '${salesMetrics.totalActiveProducts} produk aktif',
              actions: [
                _ProductsDiscountHeaderButton(
                  discounts: discounts,
                  onPressed: () => context.push('/produk/diskon'),
                ),
                CircleIconButton(
                  key: const Key('products_categories_button'),
                  icon: PhosphorIconsRegular.tag,
                  tooltip: 'Kategori',
                  onPressed: () => context.push('/produk/kategori'),
                ),
                CircleIconButton(
                  key: const Key('products_filter_button'),
                  icon: PhosphorIconsRegular.slidersHorizontal,
                  tooltip: 'Filter kategori',
                  isActive: showArchived || selectedCategory != 'Semua',
                  onPressed: () => _showFilterSheet(
                    categoryOptions,
                    selectedCategory,
                    showArchived,
                  ),
                ),
              ],
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.cobalt,
                onRefresh: _refresh,
                child: productsAsync.when(
                  loading: () => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: floatingNavBottomPadding(context),
                    ),
                    children: const [
                      SizedBox(height: 8),
                      LoadingStateView(message: 'Memuat daftar produk...'),
                    ],
                  ),
                  error: (error, _) => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: floatingNavBottomPadding(context),
                    ),
                    children: [
                      const SizedBox(height: 64),
                      ErrorStateView(
                        message: error.toString(),
                        onRetry: _refresh,
                      ),
                    ],
                  ),
                  data: (products) {
                    final segmented = _applySegment(
                      products,
                      segment,
                      salesMetrics.unitsByProductId,
                    );

                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        4,
                        16,
                        floatingNavBottomPadding(context),
                      ),
                      children: [
                        // 4 Kartu Ringkas: Total produk, Unit terjual, Pendapatan, Stok menipis
                        _ProductStatsGrid(metrics: salesMetrics),
                        const SizedBox(height: 14),

                        // Kolom Cari
                        GungSearchField(
                          fieldKey: const Key('products_search_field'),
                          controller: _searchController,
                          hintText: 'Cari nama atau kategori produk...',
                          queryText: searchQuery,
                          onChanged: (value) {
                            ref
                                .read(productSearchQueryProvider.notifier)
                                .state = value;
                          },
                          onClear: () {
                            ref
                                .read(productSearchQueryProvider.notifier)
                                .state = '';
                          },
                        ),
                        const SizedBox(height: 12),

                        // Segmented control: Semua / Terlaris / Stok menipis
                        CapsuleSegmentedControl<ProductSegment>(
                          options: const [
                            SegmentOption(
                              value: ProductSegment.all,
                              label: 'Semua',
                            ),
                            SegmentOption(
                              value: ProductSegment.bestSeller,
                              label: 'Terlaris',
                            ),
                            SegmentOption(
                              value: ProductSegment.lowStock,
                              label: 'Stok menipis',
                            ),
                          ],
                          selectedValue: segment,
                          onChanged: (value) {
                            ref.read(productSegmentProvider.notifier).state =
                                value;
                          },
                        ),
                        const SizedBox(height: 10),

                        // Chip kategori ringkas
                        SizedBox(
                          height: 48,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: [
                              for (final cat in categoryOptions) ...[
                                FilterCapsuleChip(
                                  label: cat,
                                  selected:
                                      !showArchived && selectedCategory == cat,
                                  onTap: () {
                                    ref
                                        .read(
                                          productShowArchivedProvider.notifier,
                                        )
                                        .state = false;
                                    ref
                                        .read(
                                          productCategoryFilterProvider
                                              .notifier,
                                        )
                                        .state = cat;
                                  },
                                ),
                                const SizedBox(width: 8),
                              ],
                              FilterCapsuleChip(
                                label: 'Diarsipkan',
                                selected: showArchived,
                                onTap: () {
                                  ref
                                      .read(
                                        productShowArchivedProvider.notifier,
                                      )
                                      .state = !showArchived;
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),

                        if (segmented.isEmpty)
                          EmptyStateView(
                            icon: PhosphorIconsRegular.package,
                            title: showArchived
                                ? 'Belum ada produk diarsipkan'
                                : 'Produk tidak ditemukan',
                            description: segment == ProductSegment.lowStock
                                ? 'Tidak ada produk dengan stok menipis pada filter ini.'
                                : 'Coba ubah kata kunci pencarian, segmen, atau kategori.',
                            actionLabel:
                                (searchQuery.trim().isNotEmpty ||
                                        selectedCategory != 'Semua' ||
                                        showArchived ||
                                        segment != ProductSegment.all)
                                    ? 'Reset Filter'
                                    : 'Tambah Produk',
                            onAction: (searchQuery.trim().isNotEmpty ||
                                    selectedCategory != 'Semua' ||
                                    showArchived ||
                                    segment != ProductSegment.all)
                                ? () {
                                    _searchController.clear();
                                    ref
                                        .read(
                                          productSearchQueryProvider.notifier,
                                        )
                                        .state = '';
                                    ref
                                        .read(
                                          productCategoryFilterProvider
                                              .notifier,
                                        )
                                        .state = 'Semua';
                                    ref
                                        .read(
                                          productShowArchivedProvider.notifier,
                                        )
                                        .state = false;
                                    ref
                                        .read(productSegmentProvider.notifier)
                                        .state = ProductSegment.all;
                                  }
                                : () => context.push('/produk/tambah'),
                          )
                        else
                          Column(
                            children: [
                              for (var i = 0; i < segmented.length; i++) ...[
                                if (i > 0) const SizedBox(height: 10),
                                _ProductCard(
                                  product: segmented[i],
                                  discounts: discounts,
                                  soldUnits: salesMetrics
                                          .unitsByProductId[segmented[i].id] ??
                                      0,
                                  onTap: () => context.push(
                                    '/produk/${segmented[i].id}/edit',
                                  ),
                                ),
                              ],
                            ],
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Product> _applySegment(
    List<Product> products,
    ProductSegment segment,
    Map<String, int> unitsByProductId,
  ) {
    final copy = List<Product>.from(products);
    switch (segment) {
      case ProductSegment.all:
        return copy;
      case ProductSegment.bestSeller:
        copy.sort((a, b) {
          final soldA = unitsByProductId[a.id] ?? 0;
          final soldB = unitsByProductId[b.id] ?? 0;
          final cmp = soldB.compareTo(soldA);
          return cmp != 0 ? cmp : a.name.compareTo(b.name);
        });
        return copy;
      case ProductSegment.lowStock:
        return copy.where((p) => p.stock <= 5).toList()
          ..sort((a, b) => a.stock.compareTo(b.stock));
    }
  }

  _ProductSalesMetrics _computeSalesMetrics(
    List<Product> allProducts,
    List<Order> allOrders,
  ) {
    const paidStatuses = {
      OrderStatus.dibayar,
      OrderStatus.diproses,
      OrderStatus.dikirim,
      OrderStatus.selesai,
    };

    final activeProducts = allProducts.where((p) => !p.isArchived).toList();
    final lowStockCount = activeProducts.where((p) => p.stock <= 5).length;

    var totalUnitsSold = 0;
    var totalProductRevenue = 0;
    final unitsByProductId = <String, int>{};

    for (final order in allOrders) {
      if (!paidStatuses.contains(order.status)) continue;
      for (final item in order.items) {
        totalUnitsSold += item.quantity;
        totalProductRevenue += item.lineTotal;
        unitsByProductId[item.productId] =
            (unitsByProductId[item.productId] ?? 0) + item.quantity;
      }
    }

    return _ProductSalesMetrics(
      totalActiveProducts: activeProducts.length,
      totalUnitsSold: totalUnitsSold,
      totalProductRevenue: totalProductRevenue,
      lowStockCount: lowStockCount,
      unitsByProductId: unitsByProductId,
    );
  }
}

class _ProductSalesMetrics {
  const _ProductSalesMetrics({
    required this.totalActiveProducts,
    required this.totalUnitsSold,
    required this.totalProductRevenue,
    required this.lowStockCount,
    required this.unitsByProductId,
  });

  final int totalActiveProducts;
  final int totalUnitsSold;
  final int totalProductRevenue;
  final int lowStockCount;
  final Map<String, int> unitsByProductId;
}

class _ProductStatsGrid extends StatelessWidget {
  const _ProductStatsGrid({required this.metrics});

  final _ProductSalesMetrics metrics;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _MiniStatCard(
                  label: 'Total Produk',
                  value: '${metrics.totalActiveProducts}',
                  icon: PhosphorIconsRegular.package,
                  iconColor: AppColors.cobalt,
                  iconBg: AppColors.cobaltSoft,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStatCard(
                  label: 'Unit Terjual',
                  value: '${metrics.totalUnitsSold}',
                  icon: PhosphorIconsRegular.shoppingBag,
                  iconColor: AppColors.statusSuccess,
                  iconBg: AppColors.statusSuccessBg,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: GungCobaltCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pendapatan',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.white.withValues(alpha: 0.88),
                              fontSize: 12,
                            ),
                      ),
                      const SizedBox(height: 6),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          formatRupiah(metrics.totalProductRevenue),
                          style:
                              Theme.of(context).textTheme.titleLarge?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MiniStatCard(
                  label: 'Stok Menipis',
                  value: '${metrics.lowStockCount}',
                  icon: PhosphorIconsRegular.warning,
                  iconColor: AppColors.statusPending,
                  iconBg: AppColors.statusPendingBg,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;

  @override
  Widget build(BuildContext context) {
    return GungBlueGlassCard(
      padding: const EdgeInsets.all(14),
      radius: 22,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: iconBg,
            ),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductsDiscountHeaderButton extends ConsumerWidget {
  const _ProductsDiscountHeaderButton({
    required this.discounts,
    required this.onPressed,
  });

  final List<DiscountCampaign> discounts;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now =
        discounts.isEmpty ? DateTime.now() : ref.watch(discountNowProvider);
    return CircleIconButton(
      key: const Key('products_discounts_button'),
      icon: PhosphorIconsRegular.percent,
      tooltip: 'Diskon & Jadwal',
      isActive: discounts.any((d) => d.isActiveAt(now)),
      onPressed: onPressed,
    );
  }
}

class _ProductCard extends ConsumerWidget {
  const _ProductCard({
    required this.product,
    required this.discounts,
    required this.soldUnits,
    required this.onTap,
  });

  final Product product;
  final List<DiscountCampaign> discounts;
  final int soldUnits;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now =
        discounts.isEmpty ? DateTime.now() : ref.watch(discountNowProvider);
    final pricing = resolveEffectiveProductDiscount(product, discounts, now);
    return GungBlueGlassCard(
      padding: const EdgeInsets.all(14),
      dimmed: product.isArchived,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.9),
                width: 1.2,
              ),
            ),
            child: ProductImage(
              source: product.primaryImage,
              width: 68,
              height: 68,
              borderRadius: 15,
              cacheWidth: 220,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.name,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (soldUnits > 0) ...[
                      const SizedBox(width: 6),
                      Text(
                        '$soldUnits terjual',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: AppColors.cobalt,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  product.category,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: pricing.hasDiscount
                          ? Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              runSpacing: 2,
                              children: [
                                Text(
                                  formatRupiah(pricing.finalPrice),
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(
                                        color: AppColors.statusDanger,
                                        fontWeight: FontWeight.w600,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                                Text(
                                  formatRupiah(pricing.originalPrice),
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        decoration: TextDecoration.lineThrough,
                                        fontSize: 11,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.statusDangerBg,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '-${pricing.discountPercent}%',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelSmall
                                        ?.copyWith(
                                          color: AppColors.statusDanger,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 10,
                                        ),
                                  ),
                                ),
                                if (pricing.campaign != null)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.cobaltSoft,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          PhosphorIconsRegular.clockCountdown,
                                          size: 10,
                                          color: AppColors.cobalt,
                                        ),
                                        const SizedBox(width: 3),
                                        Text(
                                          formatCountdownDuration(
                                            pricing.campaign!.endsAt
                                                .difference(now),
                                            compact: true,
                                          ),
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall
                                              ?.copyWith(
                                                color: AppColors.cobalt,
                                                fontWeight: FontWeight.w600,
                                                fontSize: 10,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            )
                          : Text(
                              formatRupiah(product.price),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w500,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                    ),
                    const SizedBox(width: 8),
                    StockBadge(
                      stock: product.stock,
                      isArchived: product.isArchived,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
