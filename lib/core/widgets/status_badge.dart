import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../models/order.dart';
import '../../theme/app_colors.dart';

/// Badge status pesanan dengan warna dan teks status eksplisit.
class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({
    super.key,
    required this.status,
    this.compact = false,
  });

  final OrderStatus status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final style = _styleForOrderStatus(status);
    return _StatusPill(
      label: status.label,
      textColor: style.text,
      backgroundColor: style.bg,
      borderColor: style.border,
      compact: compact,
    );
  }
}

/// Badge status aktif/nonaktif pelanggan dengan ikon dan teks.
class CustomerStatusBadge extends StatelessWidget {
  const CustomerStatusBadge({super.key, required this.isActive});

  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return _StatusPill(
      label: isActive ? 'Aktif' : 'Nonaktif',
      icon: isActive
          ? PhosphorIconsFill.checkCircle
          : PhosphorIconsFill.prohibit,
      textColor: isActive ? AppColors.statusSuccess : AppColors.statusDanger,
      backgroundColor:
          isActive ? AppColors.statusSuccessBg : AppColors.statusDangerBg,
      borderColor:
          isActive ? AppColors.statusSuccessBorder : AppColors.statusDangerBorder,
    );
  }
}

/// Badge status stok produk (Aman, Menipis <= 5, Habis, atau Diarsipkan).
class StockBadge extends StatelessWidget {
  const StockBadge({
    super.key,
    required this.stock,
    this.isArchived = false,
  });

  final int stock;
  final bool isArchived;

  @override
  Widget build(BuildContext context) {
    if (isArchived) {
      return const _StatusPill(
        label: 'Diarsipkan',
        textColor: AppColors.textSecondary,
        backgroundColor: AppColors.background,
        borderColor: AppColors.border,
        compact: true,
      );
    }

    if (stock <= 0) {
      return const _StatusPill(
        label: 'Stok habis',
        textColor: AppColors.statusDanger,
        backgroundColor: AppColors.statusDangerBg,
        borderColor: AppColors.statusDangerBorder,
        compact: true,
      );
    }

    if (stock <= 5) {
      return _StatusPill(
        label: 'Menipis ($stock)',
        textColor: AppColors.statusPending,
        backgroundColor: AppColors.statusPendingBg,
        borderColor: AppColors.statusPendingBorder,
        compact: true,
      );
    }

    return _StatusPill(
      label: 'Stok $stock',
      textColor: AppColors.statusSuccess,
      backgroundColor: AppColors.statusSuccessBg,
      borderColor: AppColors.statusSuccessBorder,
      compact: true,
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
    this.icon,
    this.compact = false,
  });

  final String label;
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;
  final IconData? icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: compact ? 12 : 13,
              color: textColor,
            ),
            const SizedBox(width: 4),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

({Color text, Color bg, Color border}) _styleForOrderStatus(OrderStatus status) {
  switch (status) {
    case OrderStatus.menungguPembayaran:
      return (
        text: AppColors.statusPending,
        bg: AppColors.statusPendingBg,
        border: AppColors.statusPendingBorder,
      );
    case OrderStatus.dibayar:
    case OrderStatus.diproses:
    case OrderStatus.dikirim:
      return (
        text: AppColors.statusActive,
        bg: AppColors.statusActiveBg,
        border: AppColors.statusActiveBorder,
      );
    case OrderStatus.selesai:
      return (
        text: AppColors.statusSuccess,
        bg: AppColors.statusSuccessBg,
        border: AppColors.statusSuccessBorder,
      );
    case OrderStatus.dibatalkan:
      return (
        text: AppColors.statusDanger,
        bg: AppColors.statusDangerBg,
        border: AppColors.statusDangerBorder,
      );
  }
}
