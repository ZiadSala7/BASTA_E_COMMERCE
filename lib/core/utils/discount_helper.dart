/// The API keeps returning `compareAtPrice` after `discountEndDate` passes,
/// which would show a stale strike-through price and "% off" badge.
/// Returns [compareAtPrice] only while the discount is still running.
double? activeCompareAtPrice(double? compareAtPrice, Object? discountEndDate) {
  if (compareAtPrice == null) return null;
  final raw = discountEndDate?.toString().trim() ?? '';
  if (raw.isEmpty) return compareAtPrice;
  final endsAt = DateTime.tryParse(raw);
  if (endsAt == null) return compareAtPrice;
  return endsAt.isAfter(DateTime.now()) ? compareAtPrice : null;
}
