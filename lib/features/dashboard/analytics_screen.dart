import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/widgets/async_state_view.dart';
import '../../models/order.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import '../orders/orders_providers.dart';

enum AnalyticsPeriod {
  today('Hari ini'),
  week('Minggu'),
  month('Bulan');

  const AnalyticsPeriod(this.label);
  final String label;
}

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  AnalyticsPeriod _period = AnalyticsPeriod.week;

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(allOrdersProvider);

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const GungPageHeader(
                title: 'Analitik Penjualan',
                showBack: true,
                backButtonKey: Key('analytics_back_button'),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.cobalt,
                  onRefresh: () => ref.refresh(allOrdersProvider.future),
                  child: ordersAsync.when(
                    loading: () => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 150),
                        LoadingStateView(message: 'Menghitung analitik...'),
                      ],
                    ),
                    error: (error, _) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 64),
                        ErrorStateView(
                          message: error.toString(),
                          onRetry: () => ref.invalidate(allOrdersProvider),
                        ),
                      ],
                    ),
                    data: (orders) {
                      if (orders.isEmpty) {
                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            const SizedBox(height: 48),
                            EmptyStateView(
                              icon: PhosphorIconsRegular.chartBar,
                              title: 'Belum ada data penjualan',
                              description:
                                  'Analitik pendapatan akan muncul setelah ada transaksi masuk.',
                            ),
                          ],
                        );
                      }

                      final analytics = _computeAnalytics(orders, _period);

                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          MediaQuery.paddingOf(context).bottom + 28,
                        ),
                        children: [
                          // Chip periode: Hari ini / Minggu / Bulan
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                for (var i = 0;
                                    i < AnalyticsPeriod.values.length;
                                    i++) ...[
                                  if (i > 0) const SizedBox(width: 8),
                                  FilterCapsuleChip(
                                    key: Key(
                                      'analytics_period_${AnalyticsPeriod.values[i].name}',
                                    ),
                                    label: AnalyticsPeriod.values[i].label,
                                    selected:
                                        _period == AnalyticsPeriod.values[i],
                                    onTap: () {
                                      setState(() {
                                        _period = AnalyticsPeriod.values[i];
                                      });
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Kartu total pendapatan vs periode lalu
                          _RevenueComparisonCard(data: analytics),
                          const SizedBox(height: 16),

                          // Grafik batang dengan batang terpilih disorot
                          GungCard(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Grafik Pendapatan',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  analytics.rangeSubtitle,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(fontSize: 12),
                                ),
                                const SizedBox(height: 14),
                                AnalyticsBarChart(points: analytics.bars),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Ringkasan transaksi periode ini
                          GungCard(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ringkasan Periode',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w500),
                                ),
                                const SizedBox(height: 12),
                                _SummaryRow(
                                  label: 'Pesanan Terbayar',
                                  value: '${analytics.paidOrdersCount} pesanan',
                                ),
                                const SizedBox(height: 8),
                                _SummaryRow(
                                  label: 'Rata-rata Nilai Pesanan',
                                  value: formatRupiah(analytics.averageOrderValue),
                                ),
                                const SizedBox(height: 8),
                                _SummaryRow(
                                  label: 'Menunggu Pembayaran',
                                  value:
                                      '${analytics.pendingOrdersCount} pesanan',
                                  valueColor: AppColors.statusPending,
                                ),
                                const SizedBox(height: 8),
                                _SummaryRow(
                                  label: 'Dibatalkan',
                                  value:
                                      '${analytics.cancelledOrdersCount} pesanan',
                                  valueColor: AppColors.statusDanger,
                                ),
                              ],
                            ),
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
      ),
    );
  }

  _AnalyticsResult _computeAnalytics(
    List<Order> orders,
    AnalyticsPeriod period,
  ) {
    const paidStatuses = {
      OrderStatus.dibayar,
      OrderStatus.diproses,
      OrderStatus.dikirim,
      OrderStatus.selesai,
    };

    DateTime latestDay = _dateOnly(orders.first.createdAt.toLocal());
    for (final o in orders) {
      final d = _dateOnly(o.createdAt.toLocal());
      if (d.isAfter(latestDay)) latestDay = d;
    }

    late final DateTime currentStart;
    late final DateTime currentEnd;
    late final DateTime prevStart;
    late final DateTime prevEnd;
    late final String rangeSubtitle;
    final dateFmt = DateFormat('d MMM yyyy', 'id_ID');
    final shortFmt = DateFormat('d/M');

    switch (period) {
      case AnalyticsPeriod.today:
        currentStart = latestDay;
        currentEnd = latestDay.add(const Duration(days: 1));
        prevStart = latestDay.subtract(const Duration(days: 1));
        prevEnd = latestDay;
        rangeSubtitle = 'Per 4 jam · ${dateFmt.format(latestDay)}';
      case AnalyticsPeriod.week:
        currentStart = latestDay.subtract(const Duration(days: 6));
        currentEnd = latestDay.add(const Duration(days: 1));
        prevStart = currentStart.subtract(const Duration(days: 7));
        prevEnd = currentStart;
        rangeSubtitle =
            '7 hari (${dateFmt.format(currentStart)} - ${dateFmt.format(latestDay)})';
      case AnalyticsPeriod.month:
        currentStart = latestDay.subtract(const Duration(days: 27));
        currentEnd = latestDay.add(const Duration(days: 1));
        prevStart = currentStart.subtract(const Duration(days: 28));
        prevEnd = currentStart;
        rangeSubtitle =
            '4 minggu (${dateFmt.format(currentStart)} - ${dateFmt.format(latestDay)})';
    }

    final currentPaid = <Order>[];
    final prevPaid = <Order>[];
    var pendingCount = 0;
    var cancelledCount = 0;

    for (final order in orders) {
      final localDt = order.createdAt.toLocal();
      final inCurrent =
          !localDt.isBefore(currentStart) && localDt.isBefore(currentEnd);
      final inPrev = !localDt.isBefore(prevStart) && localDt.isBefore(prevEnd);

      if (inCurrent) {
        if (paidStatuses.contains(order.status)) {
          currentPaid.add(order);
        } else if (order.status == OrderStatus.menungguPembayaran) {
          pendingCount++;
        } else if (order.status == OrderStatus.dibatalkan) {
          cancelledCount++;
        }
      } else if (inPrev && paidStatuses.contains(order.status)) {
        prevPaid.add(order);
      }
    }

    final currentTotal = currentPaid.fold<int>(0, (s, o) => s + o.total);
    final prevTotal = prevPaid.fold<int>(0, (s, o) => s + o.total);
    final avgOrder =
        currentPaid.isEmpty ? 0 : (currentTotal / currentPaid.length).round();

    final bars = <AnalyticsBarPoint>[];
    switch (period) {
      case AnalyticsPeriod.today:
        for (var block = 0; block < 6; block++) {
          final startHour = block * 4;
          final endHour = startHour + 4;
          final matching = currentPaid.where((o) {
            final h = o.createdAt.toLocal().hour;
            return h >= startHour && h < endHour;
          }).toList();
          final rev = matching.fold<int>(0, (s, o) => s + o.total);
          final label = '${startHour.toString().padLeft(2, '0')}j';
          final fullLabel =
              '${startHour.toString().padLeft(2, '0')}:00 - ${endHour.toString().padLeft(2, '0')}:00';
          bars.add(
            AnalyticsBarPoint(
              label: label,
              fullLabel: fullLabel,
              revenue: rev,
              ordersCount: matching.length,
            ),
          );
        }
      case AnalyticsPeriod.week:
        for (var i = 0; i < 7; i++) {
          final day = currentStart.add(Duration(days: i));
          final matching = currentPaid
              .where((o) => _dateOnly(o.createdAt.toLocal()) == day)
              .toList();
          final rev = matching.fold<int>(0, (s, o) => s + o.total);
          bars.add(
            AnalyticsBarPoint(
              label: shortFmt.format(day),
              fullLabel: dateFmt.format(day),
              revenue: rev,
              ordersCount: matching.length,
            ),
          );
        }
      case AnalyticsPeriod.month:
        for (var w = 0; w < 4; w++) {
          final wStart = currentStart.add(Duration(days: w * 7));
          final wEnd = wStart.add(const Duration(days: 7));
          final matching = currentPaid.where((o) {
            final d = o.createdAt.toLocal();
            return !d.isBefore(wStart) && d.isBefore(wEnd);
          }).toList();
          final rev = matching.fold<int>(0, (s, o) => s + o.total);
          final endDisplay = wEnd.subtract(const Duration(days: 1));
          bars.add(
            AnalyticsBarPoint(
              label: 'Mg ${w + 1}',
              fullLabel:
                  '${shortFmt.format(wStart)} - ${shortFmt.format(endDisplay)}',
              revenue: rev,
              ordersCount: matching.length,
            ),
          );
        }
    }

    return _AnalyticsResult(
      period: period,
      currentRevenue: currentTotal,
      previousRevenue: prevTotal,
      paidOrdersCount: currentPaid.length,
      pendingOrdersCount: pendingCount,
      cancelledOrdersCount: cancelledCount,
      averageOrderValue: avgOrder,
      rangeSubtitle: rangeSubtitle,
      bars: bars,
    );
  }

  DateTime _dateOnly(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
}

class _AnalyticsResult {
  const _AnalyticsResult({
    required this.period,
    required this.currentRevenue,
    required this.previousRevenue,
    required this.paidOrdersCount,
    required this.pendingOrdersCount,
    required this.cancelledOrdersCount,
    required this.averageOrderValue,
    required this.rangeSubtitle,
    required this.bars,
  });

  final AnalyticsPeriod period;
  final int currentRevenue;
  final int previousRevenue;
  final int paidOrdersCount;
  final int pendingOrdersCount;
  final int cancelledOrdersCount;
  final int averageOrderValue;
  final String rangeSubtitle;
  final List<AnalyticsBarPoint> bars;
}

class _RevenueComparisonCard extends StatelessWidget {
  const _RevenueComparisonCard({required this.data});

  final _AnalyticsResult data;

  @override
  Widget build(BuildContext context) {
    final diff = data.currentRevenue - data.previousRevenue;
    String deltaText;
    IconData deltaIcon;
    if (data.previousRevenue == 0) {
      deltaText = data.currentRevenue > 0 ? '+100%' : '0%';
      deltaIcon = data.currentRevenue > 0
          ? PhosphorIconsRegular.trendUp
          : PhosphorIconsRegular.minus;
    } else {
      final pct = ((diff / data.previousRevenue) * 100).round();
      deltaText = '${pct >= 0 ? '+' : ''}$pct%';
      deltaIcon = pct > 0
          ? PhosphorIconsRegular.trendUp
          : (pct < 0
              ? PhosphorIconsRegular.trendDown
              : PhosphorIconsRegular.minus);
    }

    final prevLabel = switch (data.period) {
      AnalyticsPeriod.today => 'Kemarin',
      AnalyticsPeriod.week => 'Minggu lalu',
      AnalyticsPeriod.month => 'Bulan lalu',
    };

    return GungCobaltCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total Pendapatan (${data.period.label})',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.88),
                        fontSize: 13,
                      ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(deltaIcon, color: Colors.white, size: 15),
                    const SizedBox(width: 4),
                    Text(
                      deltaText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatRupiah(data.currentRevenue),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.7,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '$prevLabel: ${formatRupiah(data.previousRevenue)}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.cobaltSoft,
                  fontSize: 12.5,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor = AppColors.textPrimary,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
          ),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: valueColor,
                fontWeight: FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
        ),
      ],
    );
  }
}
