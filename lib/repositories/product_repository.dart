import '../core/formatters.dart';
import '../models/product.dart';
import 'mock_store.dart';

/// Kontrak repository produk admin.
abstract interface class ProductRepository {
  Future<List<Product>> getProducts({
    String? category,
    String? searchQuery,
    bool includeArchived = false,
  });

  Future<Product?> getProductById(String productId);

  Future<Product> createProduct(ProductInput input);

  Future<Product> updateProduct(String productId, ProductInput input);

  Future<Product> setArchived(String productId, {required bool isArchived});

  Future<void> deleteProduct(String productId);
}

class MockProductRepository implements ProductRepository {
  MockProductRepository(this._store);

  final MockStore _store;

  @override
  Future<List<Product>> getProducts({
    String? category,
    String? searchQuery,
    bool includeArchived = false,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final query = (searchQuery ?? '').trim().toLowerCase();

    return _store.products.where((product) {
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
        final matchSlug = product.slug.toLowerCase().contains(query);
        final matchCategory = product.category.toLowerCase().contains(query);
        return matchName || matchSlug || matchCategory;
      }
      return true;
    }).toList();
  }

  @override
  Future<Product?> getProductById(String productId) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    for (final p in _store.products) {
      if (p.id == productId) {
        return p;
      }
    }
    return null;
  }

  @override
  Future<Product> createProduct(ProductInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final now = DateTime.now();
    final id = 'gm-${now.millisecondsSinceEpoch}';
    final slug = slugify(input.name);
    final createdDate =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final created = Product(
      id: id,
      slug: slug.isEmpty ? id : slug,
      name: input.name.trim(),
      category: input.category,
      price: input.price,
      stock: input.stock,
      createdAt: createdDate,
      featured: input.featured,
      bannerTag: (input.bannerTag ?? '').trim().isNotEmpty
          ? input.bannerTag!.trim()
          : null,
      weightGrams: input.weightGrams > 0 ? input.weightGrams : 1000,
      tagline: input.tagline.trim(),
      description: input.description,
      specs: input.specs,
      images: List<String>.from(input.images),
      isArchived: false,
    );

    _store.products.insert(0, created);
    return created;
  }

  @override
  Future<Product> updateProduct(String productId, ProductInput input) async {
    await Future<void>.delayed(const Duration(milliseconds: 220));
    final index = _store.products.indexWhere((p) => p.id == productId);
    if (index == -1) {
      throw StateError('Produk tidak ditemukan.');
    }

    final existing = _store.products[index];
    final updatedSlug = slugify(input.name);
    final updated = existing.copyWith(
      name: input.name.trim(),
      slug: updatedSlug.isEmpty ? existing.slug : updatedSlug,
      category: input.category,
      price: input.price,
      stock: input.stock,
      featured: input.featured,
      bannerTag: (input.bannerTag ?? '').trim().isNotEmpty
          ? input.bannerTag!.trim()
          : null,
      weightGrams: input.weightGrams > 0 ? input.weightGrams : 1000,
      tagline: input.tagline.trim(),
      description: input.description,
      specs: input.specs,
      images: List<String>.from(input.images),
    );

    _store.products[index] = updated;
    return updated;
  }

  @override
  Future<Product> setArchived(
    String productId, {
    required bool isArchived,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    final index = _store.products.indexWhere((p) => p.id == productId);
    if (index == -1) {
      throw StateError('Produk tidak ditemukan.');
    }

    final updated = _store.products[index].copyWith(isArchived: isArchived);
    _store.products[index] = updated;
    return updated;
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await Future<void>.delayed(const Duration(milliseconds: 160));
    final before = _store.products.length;
    _store.products.removeWhere((p) => p.id == productId);
    if (_store.products.length == before) {
      throw StateError('Produk tidak ditemukan.');
    }
  }
}
