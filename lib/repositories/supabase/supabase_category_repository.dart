import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/formatters.dart';
import '../../models/category.dart';
import '../category_repository.dart';

class SupabaseCategoryRepository implements CategoryRepository {
  SupabaseCategoryRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<List<ProductCategoryItem>> getCategories() async {
    final rows = await _client
        .from('categories')
        .select('id, name, slug')
        .order('name', ascending: true);

    return (rows as List<dynamic>).map((raw) {
      final map = raw as Map<String, dynamic>;
      return ProductCategoryItem(
        id: map['id'].toString(),
        name: (map['name'] ?? '').toString(),
        slug: (map['slug'] ?? '').toString(),
      );
    }).toList();
  }

  @override
  Future<ProductCategoryItem> createCategory(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nama kategori wajib diisi.');
    }

    final existing = await getCategories();
    final duplicate = existing.any(
      (c) => c.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      throw StateError('Kategori "$trimmed" sudah ada.');
    }

    var slug = slugify(trimmed);
    if (slug.isEmpty) {
      slug = 'kategori-${DateTime.now().millisecondsSinceEpoch}';
    }
    if (existing.any((c) => c.slug == slug)) {
      slug = '$slug-${DateTime.now().millisecondsSinceEpoch % 1000}';
    }

    final row = await _client
        .from('categories')
        .insert({'name': trimmed, 'slug': slug})
        .select('id, name, slug')
        .single();

    return ProductCategoryItem(
      id: row['id'].toString(),
      name: (row['name'] ?? trimmed).toString(),
      slug: (row['slug'] ?? slug).toString(),
    );
  }

  @override
  Future<ProductCategoryItem> updateCategory({
    required String id,
    required String name,
  }) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nama kategori wajib diisi.');
    }

    final existing = await getCategories();
    final duplicate = existing.any(
      (c) => c.id != id && c.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      throw StateError('Kategori "$trimmed" sudah digunakan.');
    }

    final newSlug = slugify(trimmed);
    final row = await _client
        .from('categories')
        .update({
          'name': trimmed,
          if (newSlug.isNotEmpty) 'slug': newSlug,
        })
        .eq('id', id)
        .select('id, name, slug')
        .single();

    // Sinkronkan nama kategori pada produk terkait agar tampilan web/admin konsisten.
    await _client
        .from('products')
        .update({'category_name': trimmed})
        .eq('category_id', id);

    return ProductCategoryItem(
      id: row['id'].toString(),
      name: (row['name'] ?? trimmed).toString(),
      slug: (row['slug'] ?? newSlug).toString(),
    );
  }

  @override
  Future<void> deleteCategory(String id) async {
    final linked = await _client
        .from('products')
        .select('id')
        .eq('category_id', id);
    final usedCount = (linked as List<dynamic>).length;
    if (usedCount > 0) {
      throw StateError(
        'Kategori masih digunakan oleh $usedCount produk. Pindahkan atau hapus produk terkait terlebih dahulu.',
      );
    }
    await _client.from('categories').delete().eq('id', id);
  }
}
