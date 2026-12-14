import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/product_review.dart';
import '../review_repository.dart';

class SupabaseReviewRepository implements ReviewRepository {
  SupabaseReviewRepository(this._client);

  final SupabaseClient _client;

  static const String _selectColumns =
      'id, product_id, order_id, user_id, author_name, rating, comment, media_urls, created_at, products:product_id(name)';

  ProductReview _mapRow(Map<String, dynamic> row) {
    final prodMap = row['products'] as Map<String, dynamic>?;
    final mediaRaw = (row['media_urls'] as List<dynamic>?) ?? const [];
    return ProductReview(
      id: row['id'].toString(),
      productId: row['product_id'].toString(),
      productName: (prodMap?['name'] ?? 'Produk').toString(),
      orderId: row['order_id'].toString(),
      userId: row['user_id'].toString(),
      authorName: (row['author_name'] ?? 'Pembeli').toString(),
      rating: (row['rating'] as num?)?.toInt().clamp(1, 5) ?? 5,
      comment: (row['comment'] ?? '').toString(),
      mediaUrls: mediaRaw
          .map((e) => e.toString())
          .where((s) => s.isNotEmpty)
          .toList(),
      createdAt:
          DateTime.tryParse((row['created_at'] ?? '').toString()) ??
              DateTime.now(),
    );
  }

  @override
  Future<List<ProductReview>> getReviews({
    int? ratingFilter,
    String? searchQuery,
  }) async {
    final rows = await _client
        .from('product_reviews')
        .select(_selectColumns)
        .order('created_at', ascending: false);

    final q = (searchQuery ?? '').trim().toLowerCase();
    return (rows as List<dynamic>)
        .whereType<Map<String, dynamic>>()
        .map(_mapRow)
        .where((r) {
      if (ratingFilter != null) {
        if (ratingFilter <= 2) {
          if (r.rating > 2) return false;
        } else if (r.rating != ratingFilter) {
          return false;
        }
      }
      if (q.isNotEmpty) {
        return r.authorName.toLowerCase().contains(q) ||
            r.productName.toLowerCase().contains(q) ||
            r.comment.toLowerCase().contains(q);
      }
      return true;
    }).toList();
  }

  @override
  Future<void> deleteReview(String reviewId) async {
    await _client.from('product_reviews').delete().eq('id', reviewId);
  }
}
