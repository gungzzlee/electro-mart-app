import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/product_image.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/admin_user.dart';
import '../../models/order.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import '../customers/customers_providers.dart';
import 'orders_providers.dart';

class OrdersListScreen extends ConsumerStatefulWidget {
  const OrdersListScreen({super.key});

  @override
  ConsumerState<OrdersListScreen> createState() => _OrdersListScreenState();
}

class _OrdersListScreenState extends ConsumerState<OrdersListScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(orderSearchQueryProvider);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(allCustomersProvider);
    ref.invalidate(allOrdersProvider);
    ref.invalidate(filteredOrdersProvider);
    await ref.read(filteredOrdersProvider.future);
  }

  Future<void> _showStatusFilterSheet(
    List<Order> allOrders,
    OrderStatus? activeStatus,
  ) async {
    final tabs = <OrderStatus?>[null, ...OrderStatus.values];
    await showGungBottomSheet<void>(
      context,
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            Text(
              'Filter Status Pesanan',
              style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 10,
              children: [
                for (final status in tabs)
                  FilterCapsuleChip(
                    label: status == null
                        ? 'Semua (${allOrders.length})'
                        : '${status.label} (${allOrders.where((o) => o.status == status).length})',
                    selected: activeStatus == status,
                    onTap: () {
                      ref.read(orderStatusFilterProvider.notifier).state =
                          status;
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
    final activeStatus = ref.watch(orderStatusFilterProvider);
    final searchQuery = ref.watch(orderSearchQueryProvider);
    final allOrders = ref.watch(allOrdersProvider).valueOrNull ?? const [];
    final allCustomers =
        ref.watch(allCustomersProvider).valueOrNull ?? const [];
    final ordersAsync = ref.watch(filteredOrdersProvider);

    final customersById = {
      for (final c in allCustomers) c.id: c,
    };

    final tabs = <OrderStatus?>[null, ...OrderStatus.values];

    return CobaltAmbientBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            GungPageHeader(
              title: 'Pesanan',
              subtitle: '${allOrders.length} total pesanan',
              actions: [
                CircleIconButton(
                  key: const Key('orders_filter_button'),
                  icon: PhosphorIconsRegular.slidersHorizontal,
                  tooltip: 'Filter status',
                  isActive: activeStatus != null,
                  onPressed: () =>
                      _showStatusFilterSheet(allOrders, activeStatus),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
              child: GungSearchField(
                fieldKey: const Key('orders_search_field'),
                controller: _searchController,
                hintText: 'Cari nomor pesanan atau pembeli...',
                queryText: searchQuery,
                onChanged: (value) {
                  ref.read(orderSearchQueryProvider.notifier).state = value;
                },
                onClear: () {
                  ref.read(orderSearchQueryProvider.notifier).state = '';
                },
              ),
            ),
            SizedBox(
              height: 48,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: tabs.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final status = tabs[index];
                  final isSelected = activeStatus == status;
                  final count = status == null
                      ? allOrders.length
                      : allOrders.where((o) => o.status == status).length;
                  final label = status == null
                      ? 'Semua ($count)'
                      : '${status.label} ($count)';

                  return FilterCapsuleChip(
                    label: label,
                    selected: isSelected,
                    onTap: () {
                      ref.read(orderStatusFilterProvider.notifier).state =
                          status;
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.cobalt,
                onRefresh: _refresh,
                child: ordersAsync.when(
                  loading: () => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: floatingNavBottomPadding(context),
                    ),
                    children: const [
                      SizedBox(height: 150),
                      LoadingStateView(message: 'Memuat daftar pesanan...'),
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
                  data: (orders) {
                    if (orders.isEmpty) {
                      final hasFilter =
                          activeStatus != null || searchQuery.trim().isNotEmpty;
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.only(
                          bottom: floatingNavBottomPadding(context),
                        ),
                        children: [
                          const SizedBox(height: 36),
                          EmptyStateView(
                            icon: PhosphorIconsRegular.receipt,
                            title: 'Pesanan tidak ditemukan',
                            description: hasFilter
                                ? 'Tidak ada pesanan yang cocok dengan status atau kata kunci tersebut.'
                                : 'Belum ada pesanan masuk.',
                            actionLabel: hasFilter ? 'Reset Filter' : null,
                            onAction: hasFilter
                                ? () {
                                    _searchController.clear();
                                    ref
                                        .read(orderSearchQueryProvider.notifier)
                                        .state = '';
                                    ref
                                        .read(
                                          orderStatusFilterProvider.notifier,
                                        )
                                        .state = null;
                                  }
                                : null,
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
                        floatingNavBottomPadding(context),
                      ),
                      itemCount: orders.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final order = orders[index];
                        return _OrderListCard(
                          order: order,
                          customer: customersById[order.userId],
                          onTap: () => context.push('/pesanan/${order.id}'),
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
    );
  }
}

class _OrderListCard extends StatelessWidget {
  const _OrderListCard({
    required this.order,
    required this.customer,
    required this.onTap,
  });

  final Order order;
  final CustomerProfile? customer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final firstItemName = order.items.isNotEmpty ? order.items.first.name : '-';
    final firstItemImage =
        order.items.isNotEmpty ? order.items.first.image : '';
    final extraCount = order.items.length - 1;
    final itemSummary =
        extraCount > 0 ? '$firstItemName + $extraCount produk lain' : firstItemName;

    final fullBuyerName = customer?.name ?? order.address.recipientName;
    final buyerFirstName = UserAvatar.firstNameOf(fullBuyerName);

    return GungBlueGlassCard(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  order.orderNumber,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ),
              const SizedBox(width: 8),
              OrderStatusBadge(status: order.status),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Foto produk pesanan
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.9),
                        width: 1.2,
                      ),
                    ),
                    child: ProductImage(
                      key: Key('order_product_image_${order.id}'),
                      source: firstItemImage,
                      width: 58,
                      height: 58,
                      borderRadius: 14,
                      cacheWidth: 180,
                    ),
                  ),
                  if (extraCount > 0)
                    Positioned(
                      right: -4,
                      bottom: -4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.activeBlack,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                        child: Text(
                          '+$extraCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      itemSummary,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        UserAvatar(
                          key: Key('order_user_avatar_${order.id}'),
                          name: fullBuyerName,
                          avatarUrl: customer?.avatarUrl,
                          size: 24,
                          useFirstNameInitialOnly: true,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            '$buyerFirstName · ${order.address.city}',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontSize: 12.5),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (order.trackingNumber != null &&
              order.trackingNumber!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.cobaltBorder, width: 1),
              ),
              child: Text(
                'Resi: ${order.trackingNumber}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: AppColors.cobalt,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: Colors.white.withValues(alpha: 0.85),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  formatTanggalID(order.createdAt),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatRupiah(order.total),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
