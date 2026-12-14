/// Spesifikasi teknis produk (`ProductSpec` pada versi web).
class ProductSpec {
  const ProductSpec({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  ProductSpec copyWith({String? label, String? value}) {
    return ProductSpec(
      label: label ?? this.label,
      value: value ?? this.value,
    );
  }
}

/// Model produk yang field-nya selaras dengan `Product` pada versi web.
class Product {
  const Product({
    required this.id,
    required this.slug,
    required this.name,
    required this.category,
    this.categoryId,
    required this.price,
    required this.stock,
    required this.createdAt,
    this.featured = false,
    this.bannerTag,
    this.weightGrams = 1000,
    this.tagline = '',
    required this.description,
    required this.specs,
    required this.images,
    this.isArchived = false,
  });

  final String id;
  final String slug;
  final String name;
  final String category;
  final String? categoryId;
  final int price;
  final int stock;
  final String createdAt;
  final bool featured;
  final String? bannerTag;
  final int weightGrams;
  final String tagline;
  final List<String> description;
  final List<ProductSpec> specs;
  final List<String> images;
  final bool isArchived;

  String get primaryImage => images.isNotEmpty ? images.first : '';

  Product copyWith({
    String? id,
    String? slug,
    String? name,
    String? category,
    String? categoryId,
    int? price,
    int? stock,
    String? createdAt,
    bool? featured,
    String? bannerTag,
    int? weightGrams,
    String? tagline,
    List<String>? description,
    List<ProductSpec>? specs,
    List<String>? images,
    bool? isArchived,
  }) {
    return Product(
      id: id ?? this.id,
      slug: slug ?? this.slug,
      name: name ?? this.name,
      category: category ?? this.category,
      categoryId: categoryId ?? this.categoryId,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      createdAt: createdAt ?? this.createdAt,
      featured: featured ?? this.featured,
      bannerTag: bannerTag ?? this.bannerTag,
      weightGrams: weightGrams ?? this.weightGrams,
      tagline: tagline ?? this.tagline,
      description: description ?? this.description,
      specs: specs ?? this.specs,
      images: images ?? this.images,
      isArchived: isArchived ?? this.isArchived,
    );
  }
}

/// Payload form untuk membuat atau memperbarui produk.
class ProductInput {
  const ProductInput({
    required this.name,
    required this.category,
    required this.price,
    required this.stock,
    required this.description,
    required this.specs,
    required this.images,
    this.featured = false,
    this.bannerTag,
    this.weightGrams = 1000,
    this.tagline = '',
  });

  final String name;
  final String category;
  final int price;
  final int stock;
  final List<String> description;
  final List<ProductSpec> specs;
  final List<String> images;
  final bool featured;
  final String? bannerTag;
  final int weightGrams;
  final String tagline;
}
