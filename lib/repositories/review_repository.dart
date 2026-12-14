import '../models/product_review.dart';
import 'mock_store.dart';

abstract interface class ReviewRepository {
  Future<List<ProductReview>> getReviews({
    int? ratingFilter,
    String? searchQuery,
  });

  Future<void> deleteReview(String reviewId);
}

class MockReviewRepository implements ReviewRepository {
  MockReviewRepository(this._store);

  final MockStore _store;

  @override
  Future<List<ProductReview>> getReviews({
    int? ratingFilter,
    String? searchQuery,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    final q = (searchQuery ?? '').trim().toLowerCase();

    final list = _store.reviews.where((r) {
      if (ratingFilter != null) {
        if (ratingFilter <= 2) {
          if (r.rating > 2) return false;
        } else if (r.rating != ratingFilter) {
          return false;
        }
      }
      if (q.isNotEmpty) {
        final matchAuthor = r.authorName.toLowerCase().contains(q);
        final matchProd = r.productName.toLowerCase().contains(q);
        final matchComment = r.comment.toLowerCase().contains(q);
        return matchAuthor || matchProd || matchComment;
      }
      return true;
    }).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return list;
  }

  @override
  Future<void> deleteReview(String reviewId) async {
    await Future<void>.delayed(const Duration(milliseconds: 140));
    final before = _store.reviews.length;
    _store.reviews.removeWhere((r) => r.id == reviewId);
    if (_store.reviews.length == before) {
      throw StateError('Ulasan tidak ditemukan.');
    }
  }
}
