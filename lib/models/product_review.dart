class ProductReview {
  const ProductReview({
    required this.id,
    required this.productId,
    required this.productName,
    required this.orderId,
    required this.userId,
    required this.authorName,
    required this.rating,
    required this.comment,
    required this.mediaUrls,
    required this.createdAt,
  });

  final String id;
  final String productId;
  final String productName;
  final String orderId;
  final String userId;
  final String authorName;
  final int rating;
  final String comment;
  final List<String> mediaUrls;
  final DateTime createdAt;
}
