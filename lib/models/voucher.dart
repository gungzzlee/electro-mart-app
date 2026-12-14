enum VoucherDiscountType {
  fixed('fixed', 'Nominal Tetap (Rp)'),
  percent('percent', 'Persentase (%)'),
  freeShipping('free_shipping', 'Gratis Ongkir');

  const VoucherDiscountType(this.code, this.label);
  final String code;
  final String label;

  static VoucherDiscountType fromCode(String? raw) {
    final norm = (raw ?? '').trim().toLowerCase();
    for (final v in VoucherDiscountType.values) {
      if (v.code == norm) return v;
    }
    return VoucherDiscountType.fixed;
  }
}

class Voucher {
  const Voucher({
    required this.id,
    required this.code,
    required this.title,
    required this.description,
    required this.discountType,
    required this.discountValue,
    this.maxDiscount,
    required this.minSubtotal,
    this.quota,
    required this.usedCount,
    required this.startsAt,
    required this.endsAt,
    required this.isActive,
  });

  final String id;
  final String code;
  final String title;
  final String description;
  final VoucherDiscountType discountType;
  final int discountValue;
  final int? maxDiscount;
  final int minSubtotal;
  final int? quota;
  final int usedCount;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool isActive;

  bool isExpiredAt(DateTime now) => !endsAt.isAfter(now);
}

class VoucherInput {
  const VoucherInput({
    required this.code,
    required this.title,
    this.description = '',
    required this.discountType,
    required this.discountValue,
    this.maxDiscount,
    required this.minSubtotal,
    this.quota,
    required this.startsAt,
    required this.endsAt,
    this.isActive = true,
  });

  final String code;
  final String title;
  final String description;
  final VoucherDiscountType discountType;
  final int discountValue;
  final int? maxDiscount;
  final int minSubtotal;
  final int? quota;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool isActive;
}
