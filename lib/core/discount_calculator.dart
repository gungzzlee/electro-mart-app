import '../models/discount_campaign.dart';
import '../models/product.dart';

class EffectiveProductPrice {
  const EffectiveProductPrice({
    required this.originalPrice,
    required this.finalPrice,
    required this.discountPercent,
    this.campaign,
  });

  final int originalPrice;
  final int finalPrice;
  final int discountPercent;
  final DiscountCampaign? campaign;

  bool get hasDiscount => discountPercent > 0 && campaign != null;
}

/// Menghitung harga efektif produk berdasarkan aturan diskon aktif.
/// Aturan terbaru (`createdAt` paling baru) menimpa aturan lama yang tumpang tindih
/// selama masih berada dalam jendela jadwal `[startsAt, endsAt)`.
EffectiveProductPrice resolveEffectiveProductDiscount(
  Product product,
  List<DiscountCampaign> campaigns, [
  DateTime? now,
]) {
  final current = now ?? DateTime.now();

  final matching = campaigns.where((c) {
    if (!c.isActiveAt(current) || c.discountPercent <= 0) return false;
    switch (c.scope) {
      case DiscountScope.all:
        return true;
      case DiscountScope.category:
        if (c.categoryId != null &&
            c.categoryId!.isNotEmpty &&
            product.categoryId != null &&
            product.categoryId!.isNotEmpty) {
          return c.categoryId == product.categoryId;
        }
        final targetCat = (c.categoryName ?? '').trim().toLowerCase();
        return targetCat.isNotEmpty &&
            product.category.trim().toLowerCase() == targetCat;
      case DiscountScope.product:
        return c.productId == product.id;
    }
  }).toList();

  if (matching.isEmpty) {
    return EffectiveProductPrice(
      originalPrice: product.price,
      finalPrice: product.price,
      discountPercent: 0,
    );
  }

  matching.sort((a, b) {
    final createdCmp = b.createdAt.compareTo(a.createdAt);
    if (createdCmp != 0) return createdCmp;
    final scopeCmp = _scopeRank(b.scope).compareTo(_scopeRank(a.scope));
    if (scopeCmp != 0) return scopeCmp;
    return b.id.compareTo(a.id);
  });

  final winner = matching.first;
  if (product.price <= 0) {
    return EffectiveProductPrice(
      originalPrice: product.price,
      finalPrice: 0,
      discountPercent: winner.discountPercent,
      campaign: winner,
    );
  }
  final computed = ((product.price * (100 - winner.discountPercent)) / 100)
      .round()
      .clamp(1, product.price);

  return EffectiveProductPrice(
    originalPrice: product.price,
    finalPrice: computed,
    discountPercent: winner.discountPercent,
    campaign: winner,
  );
}

int _scopeRank(DiscountScope scope) {
  switch (scope) {
    case DiscountScope.product:
      return 3;
    case DiscountScope.category:
      return 2;
    case DiscountScope.all:
      return 1;
  }
}
