import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../app_colors.dart';

/// Satu batang data untuk grafik analitik penjualan.
class AnalyticsBarPoint {
  const AnalyticsBarPoint({
    required this.label,
    required this.fullLabel,
    required this.revenue,
    required this.ordersCount,
  });

  final String label;
  final String fullLabel;
  final int revenue;
  final int ordersCount;
}

/// Grafik batang interaktif dengan batang terpilih disorot cobalt (#2453FF).
class AnalyticsBarChart extends StatefulWidget {
  const AnalyticsBarChart({
    super.key,
    required this.points,
    this.height = 190,
  });

  final List<AnalyticsBarPoint> points;
  final double height;

  @override
  State<AnalyticsBarChart> createState() => _AnalyticsBarChartState();
}

class _AnalyticsBarChartState extends State<AnalyticsBarChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant AnalyticsBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      _selectedIndex = null;
    }
  }

  int get _effectiveSelectedIndex {
    if (widget.points.isEmpty) return 0;
    if (_selectedIndex != null &&
        _selectedIndex! >= 0 &&
        _selectedIndex! < widget.points.length) {
      return _selectedIndex!;
    }
    var bestIdx = widget.points.length - 1;
    var bestVal = -1;
    for (var i = 0; i < widget.points.length; i++) {
      if (widget.points[i].revenue >= bestVal && widget.points[i].revenue > 0) {
        bestVal = widget.points[i].revenue;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            'Belum ada data penjualan pada periode ini.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }

    final activeIdx = _effectiveSelectedIndex;
    final activePoint = widget.points[activeIdx];
    final maxRevenue = widget.points.fold<int>(
      0,
      (m, p) => p.revenue > m ? p.revenue : m,
    );
    final safeMax = math.max(1, maxRevenue);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Readout batang terpilih
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppColors.cobaltSoft,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.cobalt,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${activePoint.fullLabel} · ${activePoint.ordersCount} pesanan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.cobalt,
                        fontWeight: FontWeight.w500,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                formatRupiah(activePoint.revenue),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: AppColors.cobalt,
                      fontWeight: FontWeight.w500,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        SizedBox(
          height: widget.height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < widget.points.length; i++)
                Expanded(
                  child: _BarColumn(
                    key: Key('analytics_bar_$i'),
                    point: widget.points[i],
                    ratio: widget.points[i].revenue / safeMax,
                    isSelected: i == activeIdx,
                    maxBarHeight: widget.height - 34,
                    onTap: () => setState(() => _selectedIndex = i),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BarColumn extends StatelessWidget {
  const _BarColumn({
    super.key,
    required this.point,
    required this.ratio,
    required this.isSelected,
    required this.maxBarHeight,
    required this.onTap,
  });

  final AnalyticsBarPoint point;
  final double ratio;
  final bool isSelected;
  final double maxBarHeight;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final barHeight = point.revenue <= 0
        ? 8.0
        : math.max(14.0, maxBarHeight * ratio.clamp(0.0, 1.0));

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 40),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                width: double.infinity,
                height: barHeight,
                constraints: const BoxConstraints(maxWidth: 32),
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                    bottom: Radius.circular(6),
                  ),
                  color: isSelected
                      ? AppColors.cobalt
                      : (point.revenue > 0
                          ? AppColors.cobaltSoft
                          : AppColors.capsuleTrack),
                  boxShadow: isSelected
                      ? const [
                          BoxShadow(
                            color: AppColors.cobaltShadow,
                            blurRadius: 12,
                            offset: Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                point.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 11,
                      color: isSelected
                          ? AppColors.cobalt
                          : AppColors.textSecondary,
                      fontWeight:
                          isSelected ? FontWeight.w600 : FontWeight.w400,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
