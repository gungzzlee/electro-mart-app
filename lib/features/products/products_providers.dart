import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/category.dart';
import '../../models/product.dart';
import '../../repositories/repository_providers.dart';
import '../dashboard/dashboard_providers.dart';
import '../discounts/discounts_providers.dart';

enum ProductSegment {
  all('Semua'),
  bestSeller('Terlaris'),
  lowStock('Stok menipis');

  const ProductSegment(this.label);
  final String label;
}

final productSearchQueryProvider = StateProvider<String>((ref) => '');
final productCategoryFilterProvider = StateProvider<String>((ref) => 'Semua');
final productShowArchivedProvider = StateProvider<bool>((ref) => false);
final productSegmentProvider =
    StateProvider<ProductSegment>((ref) => ProductSegment.all);

final categoriesProvider =
    FutureProvider.autoDispose<List<ProductCategoryItem>>((ref) async {
  return ref.watch(categoryRepositoryProvider).getCategories();
});

final productsListProvider =
    FutureProvider.autoDispose<List<Product>>((ref) async {
  final query = ref.watch(productSearchQueryProvider);
  final category = ref.watch(productCategoryFilterProvider);
  final onlyArchived = ref.watch(productShowArchivedProvider);

  final list = await ref.watch(productRepositoryProvider).getProducts(
        category: category,
        searchQuery: query,
        includeArchived: onlyArchived,
      );
  if (onlyArchived) {
    return list.where((p) => p.isArchived).toList();
  }
  return list;
});

final allProductsCountProvider =
    FutureProvider.autoDispose<List<Product>>((ref) async {
  return ref
      .watch(productRepositoryProvider)
      .getProducts(includeArchived: true);
});

final productDetailProvider =
    FutureProvider.autoDispose.family<Product?, String>((ref, productId) async {
  return ref.watch(productRepositoryProvider).getProductById(productId);
});

class ProductActionsController {
  ProductActionsController(this._ref);

  final Ref _ref;

  Future<Product> createProduct(ProductInput input) async {
    final created =
        await _ref.read(productRepositoryProvider).createProduct(input);
    _invalidateProductData();
    return created;
  }

  Future<Product> updateProduct(String productId, ProductInput input) async {
    final updated = await _ref
        .read(productRepositoryProvider)
        .updateProduct(productId, input);
    _invalidateProductData(productId: productId);
    return updated;
  }

  Future<Product> setArchived(
    String productId, {
    required bool isArchived,
  }) async {
    final updated = await _ref
        .read(productRepositoryProvider)
        .setArchived(productId, isArchived: isArchived);
    _invalidateProductData(productId: productId);
    return updated;
  }

  Future<ProductCategoryItem> createCategory(String name) async {
    final created =
        await _ref.read(categoryRepositoryProvider).createCategory(name);
    _ref.invalidate(categoriesProvider);
    return created;
  }

  Future<ProductCategoryItem> updateCategory({
    required String id,
    required String name,
  }) async {
    final updated = await _ref
        .read(categoryRepositoryProvider)
        .updateCategory(id: id, name: name);
    _ref.invalidate(categoriesProvider);
    _ref.invalidate(discountCampaignsProvider);
    _invalidateProductData();
    return updated;
  }

  Future<void> deleteCategory(String id) async {
    await _ref.read(categoryRepositoryProvider).deleteCategory(id);
    _ref.invalidate(categoriesProvider);
    _ref.invalidate(discountCampaignsProvider);
    _invalidateProductData();
  }

  Future<void> deleteProduct(String productId) async {
    await _ref.read(productRepositoryProvider).deleteProduct(productId);
    _invalidateProductData(productId: productId);
  }

  void _invalidateProductData({String? productId}) {
    _ref.invalidate(productsListProvider);
    _ref.invalidate(allProductsCountProvider);
    _ref.invalidate(dashboardSummaryProvider);
    if (productId != null) {
      _ref.invalidate(productDetailProvider(productId));
    }
  }
}

final productActionsProvider = Provider<ProductActionsController>((ref) {
  return ProductActionsController(ref);
});
