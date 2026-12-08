/// Model kategori produk GUNG MART.
class ProductCategoryItem {
  const ProductCategoryItem({
    required this.id,
    required this.name,
    required this.slug,
  });

  final String id;
  final String name;
  final String slug;

  ProductCategoryItem copyWith({
    String? id,
    String? name,
    String? slug,
  }) {
    return ProductCategoryItem(
      id: id ?? this.id,
      name: name ?? this.name,
      slug: slug ?? this.slug,
    );
  }
}
