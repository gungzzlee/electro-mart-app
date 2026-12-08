import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/formatters.dart';
import '../../models/dashboard_summary.dart';
import '../app_colors.dart';

/// Grafik tren penjualan interaktif yang dihitung langsung dari data repository.
class SalesTrendChart extends StatefulWidget {
  const SalesTrendChart({
    super.key,
    required this.points,
    this.height = 148,
  });

  final List<SalesTrendPoint> points;
  final double height;

  @override
  State<SalesTrendChart> createState() => _SalesTrendChartState();
}

class _SalesTrendChartState extends State<SalesTrendChart> {
  static final DateFormat _shortDateFormat = DateFormat('d MMM', 'id_ID');
  int? _selectedIndex;

  int get _effectiveSelectedIndex {
    if (widget.points.isEmpty) return 0;
    if (_selectedIndex != null &&
        _selectedIndex! >= 0 &&
        _selectedIndex! < widget.points.length) {
      return _selectedIndex!;
    }
    // Sorot titik terbaru yang memiliki nilai > 0, atau titik terakhir.
    for (var i = widget.points.length - 1; i >= 0; i--) {
      if (widget.points[i].revenue > 0) return i;
    }
    return widget.points.length - 1;
  }

  void _selectAtPosition(double localX, double width) {
    if (widget.points.isEmpty || width <= 0) return;
    const horizontalPad = 14.0;
    final usableWidth = math.max(1.0, width - horizontalPad * 2);
    final step = widget.points.length > 1
        ? usableWidth / (widget.points.length - 1)
        : usableWidth;
    final rawIndex = ((localX - horizontalPad) / step).round();
    final clamped = rawIndex.clamp(0, widget.points.length - 1);
    if (clamped != _selectedIndex) {
      setState(() => _selectedIndex = clamped);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.points.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            'Belum ada data tren penjualan.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }

    final activeIndex = _effectiveSelectedIndex;
    final activePoint = widget.points[activeIndex];
    final dayLabel = _shortDateFormat.format(activePoint.date);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Sorotan titik terpilih
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.cobaltSoft,
            borderRadius: BorderRadius.circular(14),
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
                  '$dayLabel · ${activePoint.ordersCount} pesanan',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.cobalt,
                        fontWeight: FontWeight.w500,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) => _selectAtPosition(
                details.localPosition.dx,
                constraints.maxWidth,
              ),
              onHorizontalDragUpdate: (details) => _selectAtPosition(
                details.localPosition.dx,
                constraints.maxWidth,
              ),
              child: SizedBox(
                width: double.infinity,
                height: widget.height,
                child: CustomPaint(
                  painter: _TrendPainter(
                    points: widget.points,
                    selectedIndex: activeIndex,
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (var i = 0; i < widget.points.length; i++)
              Flexible(
                child: GestureDetector(
                  onTap: () => setState(() => _selectedIndex = i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      DateFormat('d/M').format(widget.points[i].date),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontSize: 11,
                            color: i == activeIndex
                                ? AppColors.cobalt
                                : AppColors.textSecondary,
                            fontWeight: i == activeIndex
                                ? FontWeight.w600
                                : FontWeight.w400,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.points,
    required this.selectedIndex,
  });

  final List<SalesTrendPoint> points;
  final int selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const horizontalPad = 14.0;
    const topPad = 14.0;
    const bottomPad = 12.0;

    final chartWidth = math.max(1.0, size.width - horizontalPad * 2);
    final chartHeight = math.max(1.0, size.height - topPad - bottomPad);

    final maxRevenue = points.fold<int>(0, (maxVal, p) {
      return p.revenue > maxVal ? p.revenue : maxVal;
    });
    final effectiveMax = maxRevenue > 0 ? maxRevenue.toDouble() : 1.0;

    // Garis bantu horizontal tipis
    final gridPaint = Paint()
      ..color = AppColors.border.withValues(alpha: 0.7)
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = topPad + (chartHeight / 2) * i;
      canvas.drawLine(
        Offset(horizontalPad, y),
        Offset(size.width - horizontalPad, y),
        gridPaint,
      );
    }

    final coords = <Offset>[];
    final stepX = points.length > 1 ? chartWidth / (points.length - 1) : 0.0;
    for (var i = 0; i < points.length; i++) {
      final x = points.length > 1
          ? horizontalPad + stepX * i
          : horizontalPad + chartWidth / 2;
      final normalized = points[i].revenue / effectiveMax;
      final y = topPad + chartHeight * (1 - normalized);
      coords.add(Offset(x, y));
    }

    // Bangun kurva halus
    final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
    if (coords.length == 1) {
      linePath.lineTo(coords.first.dx + 0.1, coords.first.dy);
    } else {
      for (var i = 0; i < coords.length - 1; i++) {
        final p0 = coords[i];
        final p1 = coords[i + 1];
        final midX = (p0.dx + p1.dx) / 2;
        linePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
      }
    }

    // Area gradien cobalt di bawah kurva
    final areaPath = Path.from(linePath)
      ..lineTo(coords.last.dx, topPad + chartHeight)
      ..lineTo(coords.first.dx, topPad + chartHeight)
      ..close();

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          AppColors.cobalt.withValues(alpha: 0.20),
          AppColors.cobaltSoft.withValues(alpha: 0.35),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, topPad, size.width, chartHeight));
    canvas.drawPath(areaPath, areaPaint);

    // Garis panduan vertikal pada titik aktif
    final selectedCoord = coords[selectedIndex];
    final guidePaint = Paint()
      ..color = AppColors.cobalt.withValues(alpha: 0.28)
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(selectedCoord.dx, topPad),
      Offset(selectedCoord.dx, topPad + chartHeight),
      guidePaint,
    );

    // Stroke garis tren utama
    final linePaint = Paint()
      ..color = AppColors.cobalt
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(linePath, linePaint);

    // Titik-titik data
    for (var i = 0; i < coords.length; i++) {
      final c = coords[i];
      if (i == selectedIndex) {
        canvas.drawCircle(
          c,
          10,
          Paint()..color = AppColors.cobalt.withValues(alpha: 0.16),
        );
        canvas.drawCircle(c, 5.5, Paint()..color = Colors.white);
        canvas.drawCircle(c, 4.0, Paint()..color = AppColors.cobalt);
      } else {
        canvas.drawCircle(c, 3.0, Paint()..color = Colors.white);
        canvas.drawCircle(
          c,
          3.0,
          Paint()
            ..color = AppColors.cobalt.withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrendPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
