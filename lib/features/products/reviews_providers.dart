import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/product_review.dart';
import '../../repositories/repository_providers.dart';

final reviewsRatingFilterProvider = StateProvider<int?>((ref) => null);
final reviewsSearchQueryProvider = StateProvider<String>((ref) => '');

final allReviewsProvider =
    FutureProvider.autoDispose<List<ProductReview>>((ref) async {
  return ref.watch(reviewRepositoryProvider).getReviews();
});

final filteredReviewsProvider =
    FutureProvider.autoDispose<List<ProductReview>>((ref) async {
  final rating = ref.watch(reviewsRatingFilterProvider);
  final query = ref.watch(reviewsSearchQueryProvider);
  return ref.watch(reviewRepositoryProvider).getReviews(
        ratingFilter: rating,
        searchQuery: query,
      );
});

class ReviewActionsController {
  ReviewActionsController(this._ref);

  final Ref _ref;

  Future<void> deleteReview(String reviewId) async {
    await _ref.read(reviewRepositoryProvider).deleteReview(reviewId);
    _ref.invalidate(allReviewsProvider);
    _ref.invalidate(filteredReviewsProvider);
  }
}

final reviewActionsProvider = Provider<ReviewActionsController>((ref) {
  return ReviewActionsController(ref);
});
