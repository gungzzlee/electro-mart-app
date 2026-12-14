import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/confirm_dialog.dart';
import '../../core/widgets/gung_mart_logo.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/dashboard_summary.dart';
import '../../models/discount_campaign.dart';
import '../../models/order.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import '../auth/auth_providers.dart';
import '../chat/chat_providers.dart';
import '../discounts/discounts_providers.dart';
import '../notifications/notifications_providers.dart';
import '../orders/orders_providers.dart';
import '../products/products_providers.dart';
import '../returns/returns_providers.dart';
import 'dashboard_providers.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Keluar dari Panel Admin?',
      message:
          'Anda harus masuk kembali menggunakan akun admin untuk mengakses data.',
      confirmLabel: 'Keluar',
      isDestructive: true,
    );
    if (confirmed) {
      await ref.read(authProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(chatRealtimeSyncProvider);
    ref.watch(discountRealtimeSyncProvider);
    ref.watch(returnRealtimeSyncProvider);
    ref.watch(ordersRealtimeSyncProvider);
    ref.watch(notificationsRealtimeSyncProvider);
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final admin = ref.watch(authProvider).user;
    final unreadChatCount =
        ref.watch(totalUnreadChatCountProvider).valueOrNull ?? 0;
    final unreadNotifCount =
        ref.watch(unreadNotificationsCountProvider).valueOrNull ?? 0;
    final openReturnsCount = ref.watch(openReturnsCountProvider);
    final discountCampaigns =
        ref.watch(discountCampaignsProvider).valueOrNull ?? const [];

    return CobaltAmbientBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: _DashboardTopBar(
                unreadChatCount: unreadChatCount,
                unreadNotifCount: unreadNotifCount,
                onOpenChat: () => context.push('/chat'),
                onOpenNotifications: () => context.push('/notifikasi'),
                onLogout: () => _confirmLogout(context, ref),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.cobalt,
                onRefresh: () => ref.refresh(dashboardSummaryProvider.future),
                child: summaryAsync.when(
                  loading: () => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      12,
                      16,
                      floatingNavBottomPadding(context),
                    ),
                    children: const [
                      SizedBox(height: 8),
                      LoadingStateView(
                        message: 'Memuat ringkasan toko...',
                        variant: LoadingSkeletonVariant.dashboard,
                      ),
                    ],
                  ),
                  error: (error, _) => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      16,
                      12,
                      16,
                      floatingNavBottomPadding(context),
                    ),
                    children: [
                      const SizedBox(height: 64),
                      ErrorStateView(
                        message: error.toString(),
                        onRetry: () => ref.invalidate(dashboardSummaryProvider),
                      ),
                    ],
                  ),
                  data: (summary) {
                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        8,
                        16,
                        floatingNavBottomPadding(context),
                      ),
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Halo, ${admin?.name ?? 'Admin'}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      fontSize: 13,
                                      color: AppColors.textSecondary,
                                    ),
                              ),
                            ),
                            InkWell(
                              key: const Key('dashboard_profile_button'),
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => context.push('/profil'),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                child: Text(
                                  'Profil Admin →',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelSmall
                                      ?.copyWith(
                                        color: AppColors.cobalt,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ringkasan Toko',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                fontSize: 28,
                                fontWeight: FontWeight.w500,
                                letterSpacing: -0.7,
                                color: AppColors.textPrimary,
                              ),
                        ),
                        const SizedBox(height: 16),

                        // Grid 2x2: Total Penjualan (cobalt), Pesanan, Perlu Diproses, Stok Menipis
                        _MetricsGrid(
                          summary: summary,
                          onTapSales: () => context.push('/analitik'),
                          onTapOrders: () {
                            ref.read(orderStatusFilterProvider.notifier).state =
                                null;
                            context.go('/pesanan');
                          },
                          onTapToProcess: () {
                            ref.read(orderStatusFilterProvider.notifier).state =
                                OrderStatus.dibayar;
                            context.go('/pesanan');
                          },
                          onTapLowStock: () {
                            ref.read(productShowArchivedProvider.notifier).state =
                                false;
                            ref.read(productCategoryFilterProvider.notifier).state =
                                'Semua';
                            ref.read(productSegmentProvider.notifier).state =
                                ProductSegment.lowStock;
                            context.go('/produk');
                          },
                        ),

                        const SizedBox(height: 16),

                        // Grafik Tren Penjualan
                        _TrendSectionCard(points: summary.salesTrend),

                        const SizedBox(height: 14),
                        GungBlueGlassCard(
                          key: const Key('dashboard_discounts_card'),
                          padding: const EdgeInsets.all(14),
                          onTap: () => context.push('/produk/diskon'),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: const BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppColors.cobaltSoft,
                                ),
                                child: const Icon(
                                  PhosphorIconsRegular.percent,
                                  color: AppColors.cobalt,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Diskon & Jadwal Promo',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    _DashboardDiscountSubtitle(
                                      campaigns: discountCampaigns,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                PhosphorIconsRegular.caretRight,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),
                        GungBlueGlassCard(
                          key: const Key('dashboard_returns_card'),
                          padding: const EdgeInsets.all(14),
                          onTap: () => context.push('/retur'),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: openReturnsCount > 0
                                      ? AppColors.statusPendingBg
                                      : AppColors.cobaltSoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  PhosphorIconsRegular.arrowCounterClockwise,
                                  color: openReturnsCount > 0
                                      ? AppColors.statusPending
                                      : AppColors.cobalt,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Retur & Klaim Garansi',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      openReturnsCount > 0
                                          ? '$openReturnsCount pengajuan aktif perlu diproses'
                                          : 'Kelola pengembalian barang rusak & garansi',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                PhosphorIconsRegular.caretRight,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),
                        GungBlueGlassCard(
                          key: const Key('dashboard_reviews_card'),
                          padding: const EdgeInsets.all(14),
                          onTap: () => context.push('/produk/ulasan'),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.cobaltSoft,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  PhosphorIconsRegular.star,
                                  color: AppColors.cobalt,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Ulasan & Rating Pembeli',
                                      style: Theme.of(context)
                                          .textTheme
                                          .titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Pantau dan moderasi ulasan produk',
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                PhosphorIconsRegular.caretRight,
                                size: 18,
                                color: AppColors.textMuted,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 22),
                        _SectionHeader(
                          title: '5 Pesanan Terbaru',
                          actionLabel: 'Lihat Semua',
                          onAction: () {
                            ref.read(orderStatusFilterProvider.notifier).state =
                                null;
                            context.go('/pesanan');
                          },
                        ),
                        const SizedBox(height: 10),
                        if (summary.recentOrders.isEmpty)
                          EmptyStateView(
                            icon: PhosphorIconsRegular.receipt,
                            title: 'Belum ada pesanan',
                            description:
                                'Pesanan terbaru akan muncul di bagian ini.',
                          )
                        else
                          Column(
                            children: [
                              for (var i = 0;
                                  i < summary.recentOrders.length;
                                  i++) ...[
                                if (i > 0) const SizedBox(height: 10),
                                _RecentOrderCard(
                                  order: summary.recentOrders[i],
                                  onTap: () => context.push(
                                    '/pesanan/${summary.recentOrders[i].id}',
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
}

class _DashboardDiscountSubtitle extends ConsumerWidget {
  const _DashboardDiscountSubtitle({required this.campaigns});

  final List<DiscountCampaign> campaigns;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now =
        campaigns.isEmpty ? DateTime.now() : ref.watch(discountNowProvider);
    final activeDiscounts = campaigns.where((d) => d.isActiveAt(now)).toList()
      ..sort((a, b) => a.endsAt.compareTo(b.endsAt));
    final scheduledDiscounts =
        campaigns.where((d) => d.isScheduledAt(now)).toList()
          ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final activeDiscountsCount = activeDiscounts.length;
    final scheduledDiscountsCount = scheduledDiscounts.length;
    final discountSummaryText = activeDiscounts.isNotEmpty
        ? '$activeDiscountsCount aktif · Berakhir ${formatCountdownDuration(activeDiscounts.first.endsAt.difference(now), compact: true)}'
            '${scheduledDiscountsCount > 0 ? ' · $scheduledDiscountsCount terjadwal' : ''}'
        : scheduledDiscounts.isNotEmpty
            ? '$scheduledDiscountsCount terjadwal · Mulai ${formatCountdownDuration(scheduledDiscounts.first.startsAt.difference(now), compact: true)}'
            : 'Atur diskon bersama, kategori, atau per produk';

    return Text(
      discountSummaryText,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
    );
  }
}

class _DashboardTopBar extends StatelessWidget {
  const _DashboardTopBar({
    required this.unreadChatCount,
    required this.unreadNotifCount,
    required this.onOpenChat,
    required this.onOpenNotifications,
    required this.onLogout,
  });

  final int unreadChatCount;
  final int unreadNotifCount;
  final VoidCallback onOpenChat;
  final VoidCallback onOpenNotifications;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: GungMartLogo(markSize: 22, showAdminBadge: true),
          ),
        ),
        const SizedBox(width: 8),
        CircleIconButton(
          key: const Key('dashboard_chat_button'),
          icon: PhosphorIconsRegular.chatCircleDots,
          tooltip: 'Chat pelanggan',
          badgeCount: unreadChatCount,
          onPressed: onOpenChat,
        ),
        const SizedBox(width: 6),
        CircleIconButton(
          key: const Key('dashboard_notifications_button'),
          icon: PhosphorIconsRegular.bell,
          tooltip: 'Notifikasi',
          badgeCount: unreadNotifCount,
          onPressed: onOpenNotifications,
        ),
        const SizedBox(width: 6),
        CircleIconButton(
          key: const Key('dashboard_logout_button'),
          icon: PhosphorIconsRegular.signOut,
          tooltip: 'Keluar',
          onPressed: onLogout,
        ),
      ],
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  const _MetricsGrid({
    required this.summary,
    required this.onTapSales,
    required this.onTapOrders,
    required this.onTapToProcess,
    required this.onTapLowStock,
  });

  final DashboardSummary summary;
  final VoidCallback onTapSales;
  final VoidCallback onTapOrders;
  final VoidCallback onTapToProcess;
  final VoidCallback onTapLowStock;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _SalesHighlightTile(
                  totalSales: summary.totalSales,
                  onTap: onTapSales,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  title: 'Pesanan',
                  value: '${summary.totalOrdersCount}',
                  subtitle: 'Total transaksi',
                  icon: PhosphorIconsRegular.receipt,
                  iconColor: AppColors.cobalt,
                  iconBg: AppColors.cobaltSoft,
                  onTap: onTapOrders,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _MetricTile(
                  title: 'Perlu Diproses',
                  value: '${summary.ordersToProcessCount}',
                  subtitle: 'Dibayar & dikemas',
                  icon: PhosphorIconsRegular.clockCountdown,
                  iconColor: AppColors.cobalt,
                  iconBg: AppColors.cobaltSoft,
                  onTap: onTapToProcess,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricTile(
                  title: 'Stok Menipis',
                  value: '${summary.lowStockProducts.length}',
                  subtitle: 'Stok <= 5 unit',
                  icon: PhosphorIconsRegular.package,
                  iconColor: AppColors.statusPending,
                  iconBg: AppColors.statusPendingBg,
                  onTap: onTapLowStock,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SalesHighlightTile extends StatelessWidget {
  const _SalesHighlightTile({
    required this.totalSales,
    required this.onTap,
  });

  final int totalSales;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GungCobaltCard(
      key: const Key('dashboard_sales_card'),
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.18),
                ),
                child: Icon(
                  PhosphorIconsRegular.wallet,
                  color: Colors.white,
                  size: 18,
                ),
              ),
              const Spacer(),
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.cobaltSoft.withValues(alpha: 0.22),
                ),
                child: Icon(
                  PhosphorIconsRegular.arrowUpRight,
                  color: Colors.white,
                  size: 15,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Total Penjualan',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 12.5,
                ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRupiah(totalSales),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.4,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Pesanan terbayar',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.cobaltSoft.withValues(alpha: 0.9),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GungCard(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
              const Spacer(),
              Icon(
                PhosphorIconsRegular.arrowRight,
                size: 16,
                color: AppColors.textSecondary,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 12.5,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 24,
                  fontWeight: FontWeight.w500,
                  letterSpacing: -0.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w400,
                ),
          ),
        ],
      ),
    );
  }
}

class _TrendSectionCard extends StatelessWidget {
  const _TrendSectionCard({required this.points});

  final List<SalesTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final sevenDayTotal =
        points.fold<int>(0, (sum, point) => sum + point.revenue);

    return GungCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tren Penjualan',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Akumulasi 7 hari terakhir',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 12,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatRupiah(sevenDayTotal),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SalesTrendChart(points: points),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
        TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
          ),
          onPressed: onAction,
          child: Text(actionLabel),
        ),
      ],
    );
  }
}

class _RecentOrderCard extends StatelessWidget {
  const _RecentOrderCard({
    required this.order,
    required this.onTap,
  });

  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GungCard(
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
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  '${order.address.recipientName} · ${order.totalItemsCount} barang',
                  style: Theme.of(context).textTheme.bodySmall,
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
          const SizedBox(height: 4),
          Text(
            formatTanggalID(order.createdAt),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                ),
          ),
        ],
      ),
    );
  }
}
