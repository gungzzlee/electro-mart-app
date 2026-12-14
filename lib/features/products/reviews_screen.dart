import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/formatters.dart';
import '../../core/widgets/async_state_view.dart';
import '../../core/widgets/product_image.dart';
import '../../models/product_review.dart';
import '../../theme/app_colors.dart';
import '../../theme/widgets/widgets.dart';
import 'reviews_providers.dart';

class ReviewsScreen extends ConsumerStatefulWidget {
  const ReviewsScreen({super.key});

  @override
  ConsumerState<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends ConsumerState<ReviewsScreen> {
  final _searchController = TextEditingController();
  String? _deletingId;

  @override
  void initState() {
    super.initState();
    _searchController.text = ref.read(reviewsSearchQueryProvider);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    ref.invalidate(allReviewsProvider);
    ref.invalidate(filteredReviewsProvider);
    await ref.read(filteredReviewsProvider.future);
  }

  Future<void> _confirmDelete(ProductReview review) async {
    final ok = await showConfirmBottomSheet(
      context,
      title: 'Hapus Ulasan Pembeli?',
      message:
          'Ulasan bintang ${review.rating} oleh ${review.authorName} pada "${review.productName}" akan dihapus permanen.',
      confirmLabel: 'Hapus',
      isDestructive: true,
    );
    if (!ok || !mounted) return;

    setState(() => _deletingId = review.id);
    try {
      await ref.read(reviewActionsProvider).deleteReview(review.id);
      if (mounted) {
        showGungSnackBar(
          context,
          'Ulasan berhasil dihapus.',
          type: GungSnackBarType.success,
        );
      }
    } catch (e) {
      if (mounted) {
        showGungSnackBar(
          context,
          'Gagal menghapus ulasan: $e',
          type: GungSnackBarType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _deletingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allReviews = ref.watch(allReviewsProvider).valueOrNull ?? const <ProductReview>[];
    final reviewsAsync = ref.watch(filteredReviewsProvider);
    final ratingFilter = ref.watch(reviewsRatingFilterProvider);
    final query = ref.watch(reviewsSearchQueryProvider);

    final avgRating = allReviews.isEmpty
        ? 0.0
        : allReviews.fold<int>(0, (s, r) => s + r.rating) / allReviews.length;

    return Scaffold(
      body: CobaltAmbientBackground(
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const GungPageHeader(
                title: 'Ulasan Produk',
                subtitle: 'Pantau & moderasi ulasan pembeli',
                showBack: true,
                backButtonKey: Key('reviews_back_button'),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.cobalt,
                  onRefresh: _refresh,
                  child: reviewsAsync.when(
                    loading: () => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 8),
                        LoadingStateView(message: 'Memuat ulasan produk...'),
                      ],
                    ),
                    error: (error, _) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        const SizedBox(height: 64),
                        ErrorStateView(
                          message: error.toString(),
                          onRetry: _refresh,
                        ),
                      ],
                    ),
                    data: (reviews) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(
                          16,
                          4,
                          16,
                          MediaQuery.paddingOf(context).bottom + 24,
                        ),
                        children: [
                          GungBlueGlassCard(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: const BoxDecoration(
                                    color: AppColors.cobaltSoft,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.star_rounded,
                                    color: Color(0xFFF59E0B),
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        allReviews.isEmpty
                                            ? 'Belum ada rating'
                                            : '${avgRating.toStringAsFixed(1)} / 5.0 Rata-rata Toko',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w600,
                                            ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${allReviews.length} ulasan masuk dari pesanan selesai',
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          GungSearchField(
                            controller: _searchController,
                            hintText: 'Cari produk, nama pembeli, atau ulasan...',
                            queryText: query,
                            onChanged: (val) => ref
                                .read(reviewsSearchQueryProvider.notifier)
                                .state = val,
                            onClear: () {
                              _searchController.clear();
                              ref
                                  .read(reviewsSearchQueryProvider.notifier)
                                  .state = '';
                            },
                          ),
                          const SizedBox(height: 10),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                FilterCapsuleChip(
                                  label: 'Semua',
                                  selected: ratingFilter == null,
                                  onTap: () => ref
                                      .read(reviewsRatingFilterProvider.notifier)
                                      .state = null,
                                ),
                                const SizedBox(width: 8),
                                for (final r in const [5, 4, 3, 2]) ...[
                                  FilterCapsuleChip(
                                    label: r == 2 ? '≤ 2 ★' : '$r ★',
                                    selected: ratingFilter == r,
                                    onTap: () => ref
                                        .read(
                                          reviewsRatingFilterProvider.notifier,
                                        )
                                        .state = r,
                                  ),
                                  const SizedBox(width: 8),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (reviews.isEmpty)
                            EmptyStateView(
                              icon: PhosphorIconsRegular.star,
                              title: 'Tidak ada ulasan',
                              description:
                                  'Belum ada ulasan yang sesuai dengan filter saat ini.',
                              actionLabel:
                                  (ratingFilter != null || query.isNotEmpty)
                                      ? 'Reset Filter'
                                      : null,
                              onAction:
                                  (ratingFilter != null || query.isNotEmpty)
                                      ? () {
                                          _searchController.clear();
                                          ref
                                              .read(
                                                reviewsSearchQueryProvider
                                                    .notifier,
                                              )
                                              .state = '';
                                          ref
                                              .read(
                                                reviewsRatingFilterProvider
                                                    .notifier,
                                              )
                                              .state = null;
                                        }
                                      : null,
                            )
                          else
                            for (var i = 0; i < reviews.length; i++) ...[
                              if (i > 0) const SizedBox(height: 10),
                              _ReviewCard(
                                review: reviews[i],
                                isDeleting: _deletingId == reviews[i].id,
                                onDelete: () => _confirmDelete(reviews[i]),
                              ),
                            ],
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.review,
    required this.isDeleting,
    required this.onDelete,
  });

  final ProductReview review;
  final bool isDeleting;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return GungCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(name: review.authorName, size: 34),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.authorName,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    Text(
                      '${review.productName} · ${formatTanggalSingkatID(review.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 11.5,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Hapus Ulasan',
                onPressed: isDeleting ? null : onDelete,
                icon: const Icon(
                  PhosphorIconsRegular.trash,
                  size: 18,
                  color: AppColors.statusDanger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var s = 1; s <= 5; s++)
                Icon(
                  Icons.star_rounded,
                  size: 16,
                  color: s <= review.rating
                      ? const Color(0xFFF59E0B)
                      : AppColors.border,
                ),
              const SizedBox(width: 6),
              Text(
                '${review.rating}.0',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
              ),
            ],
          ),
          if (review.comment.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              review.comment,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                  ),
            ),
          ],
          if (review.mediaUrls.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 58,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: review.mediaUrls.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) => ProductImage(
                  source: review.mediaUrls[idx],
                  width: 58,
                  height: 58,
                  borderRadius: 10,
                  cacheWidth: 160,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
