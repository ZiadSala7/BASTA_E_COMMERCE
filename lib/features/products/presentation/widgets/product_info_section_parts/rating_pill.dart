part of '../product_info_section.dart';

class _RatingPill extends StatelessWidget {
  final ProductDetailArgs product;

  const _RatingPill({required this.product});

  @override
  Widget build(BuildContext context) {
    final label = _label(AppLocalizations.of(context)!);

    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? const Color(0x26F59E0B) : const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDark ? const Color(0x66F59E0B) : const Color(0xFFFDE68A),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 17, color: Color(0xFFF59E0B)),
          const SizedBox(width: 4),
          Text(
            label,
            style: GoogleFonts.cairo(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E),
            ),
          ),
        ],
      ),
    );
  }

  /// In the app's language (APP-7); "no reviews" only when there are none.
  String _label(AppLocalizations l10n) {
    final rating = product.rating;
    final reviews = product.reviewCount;
    final hasReviews = reviews != null && reviews > 0;
    if ((rating == null || rating <= 0) && !hasReviews) {
      return l10n.noReviewsYet;
    }
    if (rating == null || rating <= 0) return l10n.reviewsCount('$reviews');
    if (!hasReviews) return rating.toStringAsFixed(1);
    return '${rating.toStringAsFixed(1)} · ${l10n.reviewsCount('$reviews')}';
  }
}
