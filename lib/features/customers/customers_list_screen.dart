import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/status_badge.dart';
import '../../models/admin_user.dart';
import '../../models/order.dart';
import '../../repositories/repository_providers.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import '../orders/orders_providers.dart';
import 'customers_providers.dart';

enum CustomerFilter {
  all('Semua'),
  active('Aktif'),
  inactive('Nonaktif'),
  newThisMonth('Baru');

  const CustomerFilter(this.label);
  final String label;
}

enum CustomerSort {
  newest('Terbaru bergabung'),
  nameAsc('Nama A–Z'),
  topSpend('Total belanja tertinggi'),
  mostOrders('Pesanan terbanyak');

  const CustomerSort(this.label);
  final String label;
}

class CustomersListScreen extends ConsumerStatefulWidget {
  const CustomersListScreen({super.key});

  @override
  ConsumerState<CustomersListScreen> createState() =>
      _CustomersListScreenState();
}

class _CustomersListScreenState extends ConsumerState<CustomersListScreen> {
  final _searchController = TextEditingController();
  bool _showSearch = false;
  CustomerFilter _filter = CustomerFilter.all;
  CustomerSort _sort = CustomerSort.newest;
  String? _updatingCustomerId;

  @override
  void initState() {
    super.initState();
    final initialQuery = ref.read(customerSearchQueryProvider);
    _searchController.text = initialQuery;
    _showSearch = initialQuery.isNotEmpty;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(allOrdersProvider);
    ref.invalidate(allCustomersProvider);
    ref.invalidate(customersListProvider);
    await ref.read(customersListProvider.future);
  }

  Future<void> _showSortSheet() async {
    await showGungBottomSheet<void>(
      context,
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            Text(
              'Urutkan Pelanggan',
              style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 14),
            for (final option in CustomerSort.values) ...[
              Material(
                color: _sort == option
                    ? AppColors.cobaltSoft
                    : Colors.white.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () {
                    setState(() => _sort = option);
                    Navigator.of(sheetContext).pop();
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              option.label,
                              style: Theme.of(sheetContext)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: _sort == option
                                        ? AppColors.cobalt
                                        : AppColors.textPrimary,
                                    fontWeight: _sort == option
                                        ? FontWeight.w500
                                        : FontWeight.w400,
                                  ),
                            ),
                          ),
                          if (_sort == option)
                            Icon(
                              PhosphorIconsFill.checkCircle,
                              size: 18,
                              color: AppColors.cobalt,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }

  Future<void> _showCardMenu(CustomerProfile customer) async {
    final nextActive = !customer.isActive;
    await showGungBottomSheet<void>(
      context,
      builder: (sheetContext) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 6),
            Text(
              customer.name,
              style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              customer.email,
              style: Theme.of(sheetContext).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: nextActive
                    ? AppColors.activeBlack
                    : AppColors.statusDanger,
                minimumSize: const Size(double.infinity, 52),
              ),
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _toggleCustomerStatus(customer);
              },
              icon: Icon(
                nextActive
                    ? PhosphorIconsRegular.checkCircle
                    : PhosphorIconsRegular.prohibit,
                size: 18,
              ),
              label: Text(
                nextActive ? 'Aktifkan Akun' : 'Nonaktifkan Akun',
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _toggleCustomerStatus(CustomerProfile customer) async {
    final nextActive = !customer.isActive;
    final confirmed = await showConfirmBottomSheet(
      context,
      title: nextActive ? 'Aktifkan Akun Pelanggan?' : 'Nonaktifkan Akun Pelanggan?',
      message: nextActive
          ? 'Akun ${customer.name} akan diaktifkan kembali dan dapat bertransaksi.'
          : 'Akun ${customer.name} akan dinonaktifkan sehingga tidak dapat bertransaksi sementara.',
      confirmLabel: nextActive ? 'Aktifkan' : 'Nonaktifkan',
      isDestructive: !nextActive,
    );
    if (!confirmed) return;

    setState(() => _updatingCustomerId = customer.id);
    try {
      await ref.read(customerActionsProvider).setCustomerActive(
            customerId: customer.id,
            isActive: nextActive,
          );
      if (mounted) {
        showGungSnackBar(
          context,
          nextActive
              ? 'Pelanggan ${customer.name} diaktifkan.'
              : 'Pelanggan ${customer.name} dinonaktifkan.',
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
    } finally {
      if (mounted) {
        setState(() => _updatingCustomerId = null);
      }
    }
  }

  Future<void> _launchPhone(String phone) async {
    try {
      final ok = await ref.read(externalLauncherServiceProvider).callPhone(phone);
      if (!ok && mounted) {
        showGungSnackBar(
          context,
          'Tidak dapat membuka telepon untuk $phone.',
          type: GungSnackBarType.error,
        );
      }
    } catch (_) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Tidak dapat membuka aplikasi telepon.',
          type: GungSnackBarType.error,
        );
      }
    }
  }

  Future<void> _launchEmail(String email) async {
    try {
      final ok = await ref.read(externalLauncherServiceProvider).sendEmail(email);
      if (!ok && mounted) {
        showGungSnackBar(
          context,
          'Tidak dapat membuka email untuk $email.',
          type: GungSnackBarType.error,
        );
      }
    } catch (_) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Tidak dapat membuka aplikasi email.',
          type: GungSnackBarType.error,
        );
      }
    }
  }

  Future<void> _copyPhone(String phone) async {
    showGungSnackBar(
      context,
      'Nomor $phone disalin.',
      type: GungSnackBarType.info,
    );
    await Clipboard.setData(ClipboardData(text: phone));
  }

  @override
  Widget build(BuildContext context) {
    final searchQuery = ref.watch(customerSearchQueryProvider);
    final allCustomers =
        ref.watch(allCustomersProvider).valueOrNull ?? const [];
    final customersAsync = ref.watch(customersListProvider);
    final orders = ref.watch(allOrdersProvider).valueOrNull ?? const [];

    final refMonth = _latestReferenceMonth(allCustomers, orders);
    final summary = _computeSummary(allCustomers, refMonth);

    return CobaltAmbientBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            GungPageHeader(
              title: 'Pelanggan',
              subtitle: '${summary.total} pelanggan terdaftar',
              actions: [
                CircleIconButton(
                  key: const Key('customers_search_toggle'),
                  icon: PhosphorIconsRegular.magnifyingGlass,
                  tooltip: 'Cari pelanggan',
                  isActive: _showSearch || searchQuery.isNotEmpty,
                  onPressed: () {
                    setState(() {
                      _showSearch = !_showSearch;
                      if (!_showSearch && searchQuery.isNotEmpty) {
                        _searchController.clear();
                        ref.read(customerSearchQueryProvider.notifier).state =
                            '';
                      }
                    });
                  },
                ),
                CircleIconButton(
                  key: const Key('customers_sort_button'),
                  icon: PhosphorIconsRegular.arrowsDownUp,
                  tooltip: 'Urutkan pelanggan',
                  isActive: _sort != CustomerSort.newest,
                  onPressed: _showSortSheet,
                ),
              ],
            ),
            if (_showSearch || searchQuery.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
                child: GungSearchField(
                  fieldKey: const Key('customers_search_field'),
                  controller: _searchController,
                  hintText: 'Cari nama, email, atau nomor HP...',
                  queryText: searchQuery,
                  onChanged: (value) {
                    ref.read(customerSearchQueryProvider.notifier).state =
                        value;
                  },
                  onClear: () {
                    ref.read(customerSearchQueryProvider.notifier).state = '';
                  },
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                color: AppColors.cobalt,
                onRefresh: _refresh,
                child: customersAsync.when(
                  loading: () => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.only(
                      bottom: floatingNavBottomPadding(context),
                    ),
                    children: const [
                      SizedBox(height: 150),
                      LoadingStateView(message: 'Memuat daftar pelanggan...'),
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
                  data: (customers) {
                    final statsMap = _computeCustomerStats(orders);
                    final visibleCustomers = _filterAndSort(
                      customers,
                      statsMap,
                      refMonth,
                    );

                    return ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        4,
                        16,
                        floatingNavBottomPadding(context),
                      ),
                      itemCount: visibleCustomers.isEmpty
                          ? 2
                          : visibleCustomers.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // 3 kartu ringkas: Total, Aktif, Baru bulan ini
                              _CustomerSummaryRow(summary: summary),
                              const SizedBox(height: 12),

                              // Chip filter: Semua, Aktif, Nonaktif, Baru
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final f in CustomerFilter.values)
                                    FilterCapsuleChip(
                                      key: Key('customer_filter_${f.name}'),
                                      label: f.label,
                                      selected: _filter == f,
                                      horizontalPadding: 14,
                                      onTap: () => setState(() => _filter = f),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                            ],
                          );
                        }

                        if (visibleCustomers.isEmpty) {
                          return EmptyStateView(
                            icon: PhosphorIconsRegular.usersThree,
                            title: 'Pelanggan tidak ditemukan',
                            description: (searchQuery.trim().isNotEmpty ||
                                    _filter != CustomerFilter.all)
                                ? 'Tidak ada pelanggan yang cocok dengan filter atau pencarian tersebut.'
                                : 'Belum ada pelanggan terdaftar.',
                            actionLabel: (searchQuery.trim().isNotEmpty ||
                                    _filter != CustomerFilter.all)
                                ? 'Reset Filter'
                                : null,
                            onAction: (searchQuery.trim().isNotEmpty ||
                                    _filter != CustomerFilter.all)
                                ? () {
                                    _searchController.clear();
                                    ref
                                        .read(
                                          customerSearchQueryProvider.notifier,
                                        )
                                        .state = '';
                                    setState(() {
                                      _filter = CustomerFilter.all;
                                    });
                                  }
                                : null,
                          );
                        }

                        final customer = visibleCustomers[index - 1];
                        return Padding(
                          padding: EdgeInsets.only(
                            bottom: index == visibleCustomers.length ? 0 : 12,
                          ),
                          child: _CustomerGlassCard(
                            customer: customer,
                            stats: statsMap[customer.id] ??
                                const _CustomerOrderStats(),
                            isUpdating: _updatingCustomerId == customer.id,
                            onMenuTap: () => _showCardMenu(customer),
                            onCallTap: () => _launchPhone(customer.phone),
                            onEmailTap: () => _launchEmail(customer.email),
                            onCopyTap: () => _copyPhone(customer.phone),
                            onDetailTap: () =>
                                context.push('/pelanggan/${customer.id}'),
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
    );
  }

  DateTime _latestReferenceMonth(
    List<CustomerProfile> customers,
    List<Order> orders,
  ) {
    DateTime? latest;
    for (final c in customers) {
      final local = c.createdAt.toLocal();
      if (latest == null || local.isAfter(latest)) latest = local;
    }
    for (final o in orders) {
      final local = o.createdAt.toLocal();
      if (latest == null || local.isAfter(latest)) latest = local;
    }
    return latest ?? DateTime.now();
  }

  _CustomersSummary _computeSummary(
    List<CustomerProfile> allCustomers,
    DateTime refMonth,
  ) {
    var active = 0;
    var newThisMonth = 0;
    for (final c in allCustomers) {
      if (c.isActive) active++;
      final joined = c.createdAt.toLocal();
      if (joined.year == refMonth.year && joined.month == refMonth.month) {
        newThisMonth++;
      }
    }
    return _CustomersSummary(
      total: allCustomers.length,
      active: active,
      newThisMonth: newThisMonth,
    );
  }

  Map<String, _CustomerOrderStats> _computeCustomerStats(List<Order> orders) {
    const paidStatuses = {
      OrderStatus.dibayar,
      OrderStatus.diproses,
      OrderStatus.dikirim,
      OrderStatus.selesai,
    };

    final countMap = <String, int>{};
    final spentMap = <String, int>{};

    for (final order in orders) {
      countMap[order.userId] = (countMap[order.userId] ?? 0) + 1;
      if (paidStatuses.contains(order.status)) {
        spentMap[order.userId] = (spentMap[order.userId] ?? 0) + order.total;
      }
    }

    final result = <String, _CustomerOrderStats>{};
    for (final id in countMap.keys) {
      result[id] = _CustomerOrderStats(
        ordersCount: countMap[id] ?? 0,
        totalSpent: spentMap[id] ?? 0,
      );
    }
    return result;
  }

  List<CustomerProfile> _filterAndSort(
    List<CustomerProfile> list,
    Map<String, _CustomerOrderStats> statsMap,
    DateTime refMonth,
  ) {
    final filtered = list.where((c) {
      switch (_filter) {
        case CustomerFilter.all:
          return true;
        case CustomerFilter.active:
          return c.isActive;
        case CustomerFilter.inactive:
          return !c.isActive;
        case CustomerFilter.newThisMonth:
          final joined = c.createdAt.toLocal();
          return joined.year == refMonth.year &&
              joined.month == refMonth.month;
      }
    }).toList();

    filtered.sort((a, b) {
      switch (_sort) {
        case CustomerSort.newest:
          return b.createdAt.compareTo(a.createdAt);
        case CustomerSort.nameAsc:
          return a.name.toLowerCase().compareTo(b.name.toLowerCase());
        case CustomerSort.topSpend:
          final spentA = statsMap[a.id]?.totalSpent ?? 0;
          final spentB = statsMap[b.id]?.totalSpent ?? 0;
          final cmp = spentB.compareTo(spentA);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
        case CustomerSort.mostOrders:
          final countA = statsMap[a.id]?.ordersCount ?? 0;
          final countB = statsMap[b.id]?.ordersCount ?? 0;
          final cmp = countB.compareTo(countA);
          return cmp != 0 ? cmp : b.createdAt.compareTo(a.createdAt);
      }
    });

    return filtered;
  }
}

class _CustomersSummary {
  const _CustomersSummary({
    required this.total,
    required this.active,
    required this.newThisMonth,
  });

  final int total;
  final int active;
  final int newThisMonth;
}

class _CustomerOrderStats {
  const _CustomerOrderStats({
    this.ordersCount = 0,
    this.totalSpent = 0,
  });

  final int ordersCount;
  final int totalSpent;
}

class _CustomerSummaryRow extends StatelessWidget {
  const _CustomerSummaryRow({required this.summary});

  final _CustomersSummary summary;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _SummaryMiniCard(
              label: 'Total',
              value: '${summary.total}',
              accentColor: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SummaryMiniCard(
              label: 'Aktif',
              value: '${summary.active}',
              accentColor: AppColors.statusSuccess,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _SummaryMiniCard(
              label: 'Baru bulan ini',
              value: '${summary.newThisMonth}',
              accentColor: AppColors.cobalt,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  const _SummaryMiniCard({
    required this.label,
    required this.value,
    required this.accentColor,
  });

  final String label;
  final String value;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return GungCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      radius: 20,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  height: 1.25,
                ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: accentColor,
                    fontSize: 22,
                    fontWeight: FontWeight.w500,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CustomerGlassCard extends StatelessWidget {
  const _CustomerGlassCard({
    required this.customer,
    required this.stats,
    required this.isUpdating,
    required this.onMenuTap,
    required this.onCallTap,
    required this.onEmailTap,
    required this.onCopyTap,
    required this.onDetailTap,
  });

  final CustomerProfile customer;
  final _CustomerOrderStats stats;
  final bool isUpdating;
  final VoidCallback onMenuTap;
  final VoidCallback onCallTap;
  final VoidCallback onEmailTap;
  final VoidCallback onCopyTap;
  final VoidCallback onDetailTap;

  static final DateFormat _shortJoinFormat = DateFormat('d MMM yy', 'id_ID');

  @override
  Widget build(BuildContext context) {
    final initials = customer.name
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((w) => w.isNotEmpty ? w[0].toUpperCase() : '')
        .join();
    final isInactive = !customer.isActive;

    return GungBlueGlassCard(
      padding: const EdgeInsets.all(16),
      dimmed: isInactive,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Bagian atas: Avatar cincin cobalt, nama, email, status, tombol titik tiga
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Opacity(
                opacity: isInactive ? 0.58 : 1.0,
                child: Container(
                  width: 50,
                  height: 50,
                  padding: const EdgeInsets.all(2.5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isInactive
                          ? AppColors.cobalt.withValues(alpha: 0.45)
                          : AppColors.cobalt,
                      width: 1.8,
                    ),
                  ),
                  child: Container(
                    decoration: const BoxDecoration(
                      color: AppColors.cobaltSoft,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: AppColors.cobalt,
                        fontWeight: FontWeight.w500,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Opacity(
                      opacity: isInactive ? 0.60 : 1.0,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customer.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  fontWeight: FontWeight.w500,
                                  fontSize: 15.5,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            customer.email,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 7),
                    CustomerStatusBadge(isActive: customer.isActive),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Material(
                color: Colors.white.withValues(alpha: 0.72),
                shape: const CircleBorder(),
                child: InkWell(
                  key: Key('customer_menu_${customer.id}'),
                  customBorder: const CircleBorder(),
                  onTap: isUpdating ? null : onMenuTap,
                  child: Tooltip(
                    message: 'Opsi akun ${customer.name}',
                    child: SizedBox(
                      width: 48,
                      height: 48,
                      child: isUpdating
                          ? const Center(
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.cobalt,
                                ),
                              ),
                            )
                          : Icon(
                              PhosphorIconsRegular.dotsThreeVertical,
                              size: 20,
                              color: AppColors.textPrimary,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Bagian tengah: 3 info berikon dalam kotak kecil
          Opacity(
            opacity: isInactive ? 0.62 : 1.0,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _InfoMetricTile(
                      icon: PhosphorIconsRegular.shoppingBag,
                      label: 'Pesanan',
                      value: '${stats.ordersCount} pesanan',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _InfoMetricTile(
                      icon: PhosphorIconsRegular.wallet,
                      label: 'Belanja',
                      value: formatRupiah(stats.totalSpent),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _InfoMetricTile(
                      icon: PhosphorIconsRegular.calendarBlank,
                      label: 'Gabung',
                      value: _shortJoinFormat
                          .format(customer.createdAt.toLocal()),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 14),

          // Bagian bawah: tombol bulat Telepon, Email, Salin nomor, & kapsul "Lihat detail"
          Row(
            children: [
              CircleIconButton(
                key: Key('customer_call_${customer.id}'),
                icon: PhosphorIconsRegular.phone,
                tooltip: 'Telepon ${customer.phone}',
                onPressed: onCallTap,
              ),
              const SizedBox(width: 6),
              CircleIconButton(
                key: Key('customer_email_${customer.id}'),
                icon: PhosphorIconsRegular.envelope,
                tooltip: 'Email ${customer.email}',
                onPressed: onEmailTap,
              ),
              const SizedBox(width: 6),
              CircleIconButton(
                key: Key('customer_copy_${customer.id}'),
                icon: PhosphorIconsRegular.copy,
                tooltip: 'Salin nomor ${customer.phone}',
                onPressed: onCopyTap,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  key: Key('customer_detail_btn_${customer.id}'),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.cobalt,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: onDetailTap,
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Lihat detail'),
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

class _InfoMetricTile extends StatelessWidget {
  const _InfoMetricTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.9),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: AppColors.cobalt),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                    fontSize: 12.5,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
