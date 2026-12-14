import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/formatters.dart';
import '../../core/supabase_config.dart';
import '../../models/product.dart';
import '../product_repository.dart';

class SupabaseProductRepository implements ProductRepository {
  SupabaseProductRepository(this._client);

  final SupabaseClient _client;

  static const String _selectColumns =
      'id, slug, name, category_id, category_name, price, stock, featured, banner_tag, weight_grams, tagline, description, specs, images, is_archived, created_at';

  @override
  Future<List<Product>> getProducts({
    String? category,
    String? searchQuery,
    bool includeArchived = false,
  }) async {
    final rows = await _client
        .from('products')
        .select(_selectColumns)
        .order('created_at', ascending: false);

    final query = (searchQuery ?? '').trim().toLowerCase();
    final products = (rows as List<dynamic>)
        .map((raw) => _mapProduct(raw as Map<String, dynamic>))
        .where((product) {
      if (!includeArchived && product.isArchived) {
        return false;
      }
      if (category != null &&
          category.isNotEmpty &&
          category != 'Semua' &&
          product.category != category) {
        return false;
      }
      if (query.isNotEmpty) {
        final matchName = product.name.toLowerCase().contains(query);
        final matchTagline = product.tagline.toLowerCase().contains(query);
        final matchCat = product.category.toLowerCase().contains(query);
        return matchName || matchTagline || matchCat;
      }
      return true;
    }).toList();

    return products;
  }

  @override
  Future<Product?> getProductById(String productId) async {
    final row = await _client
        .from('products')
        .select(_selectColumns)
        .eq('id', productId)
        .maybeSingle();
    if (row == null) return null;
    return _mapProduct(row);
  }

  @override
  Future<Product> createProduct(ProductInput input) async {
    final slug = await _generateUniqueSlug(input.name);
    final categoryId = await _resolveCategoryId(input.category);
    final resolvedImages = await _resolveAndUploadImages(
      slug: slug,
      sources: input.images,
    );

    final specsPayload =
        input.specs.map((s) => {'label': s.label, 'value': s.value}).toList();

    final row = await _client
        .from('products')
        .insert({
          'slug': slug,
          'name': input.name.trim(),
          'category_id': categoryId,
          'category_name': input.category.trim(),
          'price': input.price,
          'stock': input.stock,
          'featured': input.featured,
          'banner_tag': (input.bannerTag ?? '').trim().isNotEmpty
              ? input.bannerTag!.trim()
              : null,
          'weight_grams': input.weightGrams > 0 ? input.weightGrams : 1000,
          'tagline': input.tagline.trim(),
          'description': input.description,
          'specs': specsPayload,
          'images': resolvedImages,
          'is_archived': false,
        })
        .select(_selectColumns)
        .single();

    return _mapProduct(row);
  }

  @override
  Future<Product> updateProduct(String productId, ProductInput input) async {
    final current = await getProductById(productId);
    if (current == null) {
      throw StateError('Produk tidak ditemukan.');
    }

    final categoryId = await _resolveCategoryId(input.category);
    final resolvedImages = await _resolveAndUploadImages(
      slug: current.slug,
      sources: input.images,
    );

    final specsPayload =
        input.specs.map((s) => {'label': s.label, 'value': s.value}).toList();

    final row = await _client
        .from('products')
        .update({
          'name': input.name.trim(),
          'category_id': categoryId,
          'category_name': input.category.trim(),
          'price': input.price,
          'stock': input.stock,
          'featured': input.featured,
          'banner_tag': (input.bannerTag ?? '').trim().isNotEmpty
              ? input.bannerTag!.trim()
              : null,
          'weight_grams': input.weightGrams > 0 ? input.weightGrams : 1000,
          'tagline': input.tagline.trim(),
          'description': input.description,
          'specs': specsPayload,
          'images': resolvedImages,
        })
        .eq('id', productId)
        .select(_selectColumns)
        .single();

    return _mapProduct(row);
  }

  @override
  Future<Product> setArchived(
    String productId, {
    required bool isArchived,
  }) async {
    final row = await _client
        .from('products')
        .update({'is_archived': isArchived})
        .eq('id', productId)
        .select(_selectColumns)
        .single();
    return _mapProduct(row);
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await _client.from('products').delete().eq('id', productId);
  }

  Future<String?> _resolveCategoryId(String categoryName) async {
    final trimmed = categoryName.trim();
    if (trimmed.isEmpty) return null;
    final row = await _client
        .from('categories')
        .select('id')
        .ilike('name', trimmed)
        .maybeSingle();
    return row?['id']?.toString();
  }

  Future<String> _generateUniqueSlug(String name) async {
    var base = slugify(name);
    if (base.isEmpty) {
      base = 'produk-${DateTime.now().millisecondsSinceEpoch}';
    }

    final existing =
        await _client.from('products').select('slug').ilike('slug', '$base%');
    final taken = (existing as List<dynamic>)
        .map((e) => (e as Map<String, dynamic>)['slug'].toString())
        .toSet();

    if (!taken.contains(base)) return base;

    var counter = 2;
    while (taken.contains('$base-$counter')) {
      counter++;
    }
    return '$base-$counter';
  }

  Future<List<String>> _resolveAndUploadImages({
    required String slug,
    required List<String> sources,
  }) async {
    final results = <String>[];
    for (var i = 0; i < sources.length; i++) {
      final raw = sources[i].trim();
      if (raw.isEmpty) continue;

      if (raw.startsWith('http://') ||
          raw.startsWith('https://') ||
          raw.startsWith('/products/') ||
          raw.startsWith('assets/')) {
        results.add(raw);
        continue;
      }

      if (kIsWeb) {
        throw UnsupportedError(
          'Unggah foto produk lokal dari Flutter Web belum didukung.',
        );
      }

      final file = File(raw);
      if (!await file.exists()) {
        throw StateError('File foto produk "$raw" tidak ditemukan.');
      }

      final bytes = await file.readAsBytes();
      final lower = raw.toLowerCase();
      final ext = lower.endsWith('.png')
          ? 'png'
          : lower.endsWith('.webp')
              ? 'webp'
              : 'jpg';
      final contentType = ext == 'png'
          ? 'image/png'
          : ext == 'webp'
              ? 'image/webp'
              : 'image/jpeg';

      final objectPath =
          '$slug/${DateTime.now().millisecondsSinceEpoch}_$i.$ext';
      await _client.storage
          .from(SupabaseConfig.productImagesBucket)
          .uploadBinary(
            objectPath,
            bytes,
            fileOptions: FileOptions(upsert: true, contentType: contentType),
          );

      final publicUrl = _client.storage
          .from(SupabaseConfig.productImagesBucket)
          .getPublicUrl(objectPath);
      results.add(publicUrl);
    }
    return results;
  }

  Product _mapProduct(Map<String, dynamic> row) {
    final descRaw = row['description'];
    final description = descRaw is List
        ? descRaw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : <String>[];

    final specsRaw = row['specs'];
    final specs = specsRaw is List
        ? specsRaw
            .whereType<Map>()
            .map(
              (s) => ProductSpec(
                label: (s['label'] ?? '').toString(),
                value: (s['value'] ?? '').toString(),
              ),
            )
            .where((s) => s.label.isNotEmpty || s.value.isNotEmpty)
            .toList()
        : <ProductSpec>[];

    final imagesRaw = row['images'];
    final images = imagesRaw is List
        ? imagesRaw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList()
        : <String>[];

    return Product(
      id: row['id'].toString(),
      slug: (row['slug'] ?? '').toString(),
      name: (row['name'] ?? '').toString(),
      category: (row['category_name'] ?? 'Elektronik').toString(),
      categoryId: row['category_id']?.toString(),
      price: (row['price'] as num?)?.toInt() ?? 0,
      stock: (row['stock'] as num?)?.toInt() ?? 0,
      createdAt: (row['created_at'] ?? '').toString(),
      featured: row['featured'] == true,
      bannerTag: row['banner_tag']?.toString(),
      weightGrams: (row['weight_grams'] as num?)?.toInt() ?? 1000,
      tagline: (row['tagline'] ?? '').toString(),
      description: description,
      specs: specs,
      images: images,
      isArchived: row['is_archived'] == true,
    );
  }
}
