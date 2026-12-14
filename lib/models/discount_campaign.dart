/// Cakupan penerapan aturan diskon.
enum DiscountScope {
  all('all', 'Diskon Bersama', 'Semua produk'),
  category('category', 'Per Kategori', 'Semua produk dalam kategori'),
  product('product', 'Individual', 'Satu produk pilihan');

  const DiscountScope(this.code, this.label, this.description);
  final String code;
  final String label;
  final String description;

  static DiscountScope fromCode(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final scope in DiscountScope.values) {
      if (scope.code == normalized) return scope;
    }
    return DiscountScope.all;
  }
}

/// Tema tampilan banner diskon pada halaman toko web.
enum DiscountBannerTheme {
  cobalt('cobalt', 'Biru Elegan'),
  festive('festive', 'Hari Raya / Spesial'),
  flash('flash', 'Flash Sale'),
  gold('gold', 'Emas Premium');

  const DiscountBannerTheme(this.code, this.label);
  final String code;
  final String label;

  static DiscountBannerTheme fromCode(String? raw) {
    final normalized = (raw ?? '').trim().toLowerCase();
    for (final theme in DiscountBannerTheme.values) {
      if (theme.code == normalized) return theme;
    }
    return DiscountBannerTheme.cobalt;
  }
}

/// Model aturan diskon & jadwal promo GUNG MART.
class DiscountCampaign {
  const DiscountCampaign({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.bannerUrl,
    this.theme = DiscountBannerTheme.cobalt,
    required this.scope,
    this.categoryId,
    this.categoryName,
    this.productId,
    required this.discountPercent,
    required this.startsAt,
    required this.endsAt,
    required this.isActive,
    required this.createdAt,
  });

  final String id;
  final String title;
  final String subtitle;
  final String? bannerUrl;
  final DiscountBannerTheme theme;
  final DiscountScope scope;
  final String? categoryId;
  final String? categoryName;
  final String? productId;
  final int discountPercent;
  final DateTime startsAt;
  final DateTime endsAt;
  final bool isActive;
  final DateTime createdAt;

  bool isActiveAt(DateTime now) {
    return isActive && !now.isBefore(startsAt) && now.isBefore(endsAt);
  }

  bool isScheduledAt(DateTime now) {
    return isActive && now.isBefore(startsAt);
  }

  bool isEndedAt(DateTime now) {
    return !isActive || !now.isBefore(endsAt);
  }

  DiscountCampaign copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? bannerUrl,
    bool clearBannerUrl = false,
    DiscountBannerTheme? theme,
    DiscountScope? scope,
    String? categoryId,
    String? categoryName,
    String? productId,
    int? discountPercent,
    DateTime? startsAt,
    DateTime? endsAt,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return DiscountCampaign(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      bannerUrl: clearBannerUrl ? null : (bannerUrl ?? this.bannerUrl),
      theme: theme ?? this.theme,
      scope: scope ?? this.scope,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      productId: productId ?? this.productId,
      discountPercent: discountPercent ?? this.discountPercent,
      startsAt: startsAt ?? this.startsAt,
      endsAt: endsAt ?? this.endsAt,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

/// Payload pembuatan & pembaruan aturan diskon dari Admin.
class DiscountInput {
  const DiscountInput({
    required this.title,
    this.subtitle = '',
    this.bannerUrl,
    this.theme = DiscountBannerTheme.cobalt,
    required this.scope,
    this.categoryId,
    this.categoryName,
    this.productId,
    required this.discountPercent,
    required this.startsAt,
    required this.endsAt,
  });

  final String title;
  final String subtitle;
  final String? bannerUrl;
  final DiscountBannerTheme theme;
  final DiscountScope scope;
  final String? categoryId;
  final String? categoryName;
  final String? productId;
  final int discountPercent;
  final DateTime startsAt;
  final DateTime endsAt;
}
