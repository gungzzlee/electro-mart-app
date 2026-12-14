import '../models/discount_campaign.dart';
import 'mock_store.dart';

/// Kontrak repository manajemen diskon & jadwal promo admin.
abstract interface class DiscountRepository {
  Future<List<DiscountCampaign>> getCampaigns();

  Future<DiscountCampaign> createCampaign(DiscountInput input);

  Future<DiscountCampaign> updateCampaign(String id, DiscountInput input);

  Future<String?> uploadBannerImage(String localPath);

  Future<DiscountCampaign> setCampaignActive(
    String id, {
    required bool isActive,
  });

  Future<void> deleteCampaign(String id);
}

class MockDiscountRepository implements DiscountRepository {
  MockDiscountRepository(this._store);

  final MockStore _store;

  @override
  Future<List<DiscountCampaign>> getCampaigns() async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final copy = List<DiscountCampaign>.from(_store.discountCampaigns)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }

  @override
  Future<DiscountCampaign> createCampaign(DiscountInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    if (input.discountPercent < 1 || input.discountPercent > 95) {
      throw ArgumentError('Persentase diskon harus antara 1% hingga 95%.');
    }
    if (!input.endsAt.isAfter(input.startsAt)) {
      throw ArgumentError('Waktu berakhir harus lebih lambat dari waktu mulai.');
    }

    final now = DateTime.now();
    final created = DiscountCampaign(
      id: 'disc-${now.millisecondsSinceEpoch}',
      title: input.title.trim(),
      subtitle: input.subtitle.trim(),
      bannerUrl: input.bannerUrl,
      theme: input.theme,
      scope: input.scope,
      categoryId: input.categoryId,
      categoryName: input.categoryName,
      productId: input.productId,
      discountPercent: input.discountPercent,
      startsAt: input.startsAt,
      endsAt: input.endsAt,
      isActive: true,
      createdAt: now,
    );
    _store.discountCampaigns.insert(0, created);
    return created;
  }

  @override
  Future<DiscountCampaign> updateCampaign(
    String id,
    DiscountInput input,
  ) async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    if (input.discountPercent < 1 || input.discountPercent > 95) {
      throw ArgumentError('Persentase diskon harus antara 1% hingga 95%.');
    }
    if (!input.endsAt.isAfter(input.startsAt)) {
      throw ArgumentError('Waktu berakhir harus lebih lambat dari waktu mulai.');
    }

    final idx = _store.discountCampaigns.indexWhere((d) => d.id == id);
    if (idx == -1) {
      throw StateError('Aturan diskon tidak ditemukan.');
    }
    final existing = _store.discountCampaigns[idx];
    final updated = DiscountCampaign(
      id: existing.id,
      title: input.title.trim(),
      subtitle: input.subtitle.trim(),
      bannerUrl: input.bannerUrl,
      theme: input.theme,
      scope: input.scope,
      categoryId: input.scope == DiscountScope.category ? input.categoryId : null,
      categoryName:
          input.scope == DiscountScope.category ? input.categoryName : null,
      productId: input.scope == DiscountScope.product ? input.productId : null,
      discountPercent: input.discountPercent,
      startsAt: input.startsAt,
      endsAt: input.endsAt,
      isActive: existing.isActive,
      createdAt: existing.createdAt,
    );
    _store.discountCampaigns[idx] = updated;
    return updated;
  }

  @override
  Future<String?> uploadBannerImage(String localPath) async {
    final trimmed = localPath.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  @override
  Future<DiscountCampaign> setCampaignActive(
    String id, {
    required bool isActive,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final idx = _store.discountCampaigns.indexWhere((d) => d.id == id);
    if (idx == -1) {
      throw StateError('Aturan diskon tidak ditemukan.');
    }
    final updated = _store.discountCampaigns[idx].copyWith(isActive: isActive);
    _store.discountCampaigns[idx] = updated;
    return updated;
  }

  @override
  Future<void> deleteCampaign(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    _store.discountCampaigns.removeWhere((d) => d.id == id);
  }
}
