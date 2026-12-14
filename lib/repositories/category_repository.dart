import '../core/formatters.dart';
import '../models/category.dart';
import 'mock_store.dart';

/// Kontrak repository kategori produk.
abstract interface class CategoryRepository {
  Future<List<ProductCategoryItem>> getCategories();
  Future<ProductCategoryItem> createCategory(String name);
  Future<ProductCategoryItem> updateCategory({
    required String id,
    required String name,
  });
  Future<void> deleteCategory(String id);
}

class MockCategoryRepository implements CategoryRepository {
  MockCategoryRepository(this._store);

  final MockStore _store;

  @override
  Future<List<ProductCategoryItem>> getCategories() async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    return List.unmodifiable(_store.categories);
  }

  @override
  Future<ProductCategoryItem> createCategory(String name) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nama kategori wajib diisi.');
    }

    final exists = _store.categories.any(
      (c) => c.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) {
      throw StateError('Kategori "$trimmed" sudah ada.');
    }

    final slug = slugify(trimmed);
    final created = ProductCategoryItem(
      id: 'cat-${DateTime.now().millisecondsSinceEpoch}',
      name: trimmed,
      slug: slug,
    );
    _store.categories.add(created);
    return created;
  }

  @override
  Future<ProductCategoryItem> updateCategory({
    required String id,
    required String name,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Nama kategori wajib diisi.');
    }

    final index = _store.categories.indexWhere((c) => c.id == id);
    if (index == -1) {
      throw StateError('Kategori tidak ditemukan.');
    }

    final duplicate = _store.categories.any(
      (c) => c.id != id && c.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (duplicate) {
      throw StateError('Kategori "$trimmed" sudah digunakan.');
    }

    final oldName = _store.categories[index].name;
    final updated = _store.categories[index].copyWith(
      name: trimmed,
      slug: slugify(trimmed),
    );
    _store.categories[index] = updated;

    // Sinkronkan nama kategori pada produk yang memakai kategori lama.
    for (var i = 0; i < _store.products.length; i++) {
      if (_store.products[i].category == oldName) {
        _store.products[i] = _store.products[i].copyWith(category: trimmed);
      }
    }

    return updated;
  }

  @override
  Future<void> deleteCategory(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    final index = _store.categories.indexWhere((c) => c.id == id);
    if (index == -1) {
      throw StateError('Kategori tidak ditemukan.');
    }
    final catName = _store.categories[index].name;
    final usedCount =
        _store.products.where((p) => p.category == catName).length;
    if (usedCount > 0) {
      throw StateError(
        'Kategori "$catName" masih dipakai $usedCount produk. Pindahkan atau hapus produk terkait terlebih dahulu.',
      );
    }
    _store.categories.removeAt(index);
  }
}
