import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_config.dart';
import '../../models/discount_campaign.dart';
import '../discount_repository.dart';

class SupabaseDiscountRepository implements DiscountRepository {
  SupabaseDiscountRepository(this._client);

  final SupabaseClient _client;

  static const String _selectColumns =
      'id, title, subtitle, banner_url, theme, scope, category_id, category_name, product_id, discount_percent, starts_at, ends_at, is_active, created_at';

  @override
  Future<List<DiscountCampaign>> getCampaigns() async {
    final rows = await _client
        .from('discount_campaigns')
        .select(_selectColumns)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .map((raw) => _mapRow(raw as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> _buildPayload(DiscountInput input) async {
    if (input.discountPercent < 1 || input.discountPercent > 95) {
      throw ArgumentError('Persentase diskon harus antara 1% hingga 95%.');
    }
    if (!input.endsAt.isAfter(input.startsAt)) {
      throw ArgumentError('Waktu berakhir harus lebih lambat dari waktu mulai.');
    }

    var resolvedCategoryId = input.categoryId;
    if (input.scope == DiscountScope.category &&
        (resolvedCategoryId == null || resolvedCategoryId.isEmpty) &&
        (input.categoryName ?? '').trim().isNotEmpty) {
      final catRow = await _client
          .from('categories')
          .select('id')
          .ilike('name', input.categoryName!.trim())
          .maybeSingle();
      resolvedCategoryId = catRow?['id']?.toString();
    }

    final bannerUrl = (input.bannerUrl ?? '').trim();
    return {
      'title': input.title.trim(),
      'subtitle': input.subtitle.trim(),
      'banner_url': bannerUrl.isEmpty ? null : bannerUrl,
      'theme': input.theme.code,
      'scope': input.scope.code,
      'category_id':
          input.scope == DiscountScope.category ? resolvedCategoryId : null,
      'category_name':
          input.scope == DiscountScope.category ? input.categoryName : null,
      'product_id':
          input.scope == DiscountScope.product ? input.productId : null,
      'discount_percent': input.discountPercent,
      'starts_at': input.startsAt.toUtc().toIso8601String(),
      'ends_at': input.endsAt.toUtc().toIso8601String(),
    };
  }

  @override
  Future<DiscountCampaign> createCampaign(DiscountInput input) async {
    final payload = await _buildPayload(input);
    payload['is_active'] = true;

    final row = await _client
        .from('discount_campaigns')
        .insert(payload)
        .select(_selectColumns)
        .single();

    return _mapRow(row);
  }

  @override
  Future<DiscountCampaign> updateCampaign(
    String id,
    DiscountInput input,
  ) async {
    final payload = await _buildPayload(input);
    final row = await _client
        .from('discount_campaigns')
        .update(payload)
        .eq('id', id)
        .select(_selectColumns)
        .single();

    return _mapRow(row);
  }

  @override
  Future<String?> uploadBannerImage(String localPath) async {
    final raw = localPath.trim();
    if (raw.isEmpty) return null;
    if (raw.startsWith('http://') ||
        raw.startsWith('https://') ||
        raw.startsWith('/products/') ||
        raw.startsWith('/banners/') ||
        raw.startsWith('assets/')) {
      return raw;
    }
    if (kIsWeb) {
      throw UnsupportedError(
        'Unggah gambar banner lokal dari Flutter Web belum didukung.',
      );
    }

    final file = File(raw);
    if (!await file.exists()) {
      throw StateError('File banner tidak ditemukan.');
    }

    final bytes = await file.readAsBytes();
    final lower = raw.toLowerCase();
    final ext = lower.endsWith('.png')
        ? 'png'
        : lower.endsWith('.webp')
            ? 'webp'
            : 'jpg';
    final mimeType = ext == 'png'
        ? 'image/png'
        : ext == 'webp'
            ? 'image/webp'
            : 'image/jpeg';

    try {
      final objectPath = 'banners/${DateTime.now().millisecondsSinceEpoch}.$ext';
      await _client.storage.from(SupabaseConfig.productImagesBucket).uploadBinary(
            objectPath,
            bytes,
            fileOptions: FileOptions(upsert: true, contentType: mimeType),
          );
      return _client.storage
          .from(SupabaseConfig.productImagesBucket)
          .getPublicUrl(objectPath);
    } catch (e) {
      throw StateError('Gagal mengunggah banner promo ke storage: $e');
    }
  }

  @override
  Future<DiscountCampaign> setCampaignActive(
    String id, {
    required bool isActive,
  }) async {
    final row = await _client
        .from('discount_campaigns')
        .update({'is_active': isActive})
        .eq('id', id)
        .select(_selectColumns)
        .single();
    return _mapRow(row);
  }

  @override
  Future<void> deleteCampaign(String id) async {
    await _client.from('discount_campaigns').delete().eq('id', id);
  }

  DiscountCampaign _mapRow(Map<String, dynamic> row) {
    return DiscountCampaign(
      id: row['id'].toString(),
      title: (row['title'] ?? '').toString(),
      subtitle: (row['subtitle'] ?? '').toString(),
      bannerUrl: row['banner_url']?.toString(),
      theme: DiscountBannerTheme.fromCode(row['theme']?.toString()),
      scope: DiscountScope.fromCode(row['scope']?.toString()),
      categoryId: row['category_id']?.toString(),
      categoryName: row['category_name']?.toString(),
      productId: row['product_id']?.toString(),
      discountPercent: (row['discount_percent'] as num?)?.toInt() ?? 0,
      startsAt:
          DateTime.tryParse((row['starts_at'] ?? '').toString()) ??
              DateTime.now(),
      endsAt:
          DateTime.tryParse((row['ends_at'] ?? '').toString()) ??
              DateTime.now(),
      isActive: row['is_active'] != false,
      createdAt:
          DateTime.tryParse((row['created_at'] ?? '').toString()) ??
              DateTime.now(),
    );
  }
}
