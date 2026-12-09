/// The API keeps returning `compareAtPrice` after `discountEndDate` passes,
/// which would show a stale strike-through price and "% off" badge.
/// Returns [compareAtPrice] only while the discount is still running.
double? _num(Object? value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

/// The price to pay now: the server's `activePrice` when it sends one (after
/// a discount ends that is the regular price, not the old sale price), else
/// [fallback] (older servers).
double? serverActivePrice(Map<dynamic, dynamic> json, double? fallback) =>
    _num(json['activePrice']) ?? fallback;

/// The price to strike through: from `isSaleActive` when the server sends it,
/// else [fallback] (the client-side date rule below).
double? serverCompareAtPrice(Map<dynamic, dynamic> json, double? fallback) {
  if (!json.containsKey('isSaleActive')) return fallback;
  if (json['isSaleActive'] != true) return null;
  return _num(json['activeCompareAtPrice'] ?? json['compareAtPrice']);
}

double? activeCompareAtPrice(double? compareAtPrice, Object? discountEndDate) {
  if (compareAtPrice == null) return null;
  final raw = discountEndDate?.toString().trim() ?? '';
  if (raw.isEmpty) return compareAtPrice;
  final endsAt = DateTime.tryParse(raw);
  if (endsAt == null) return compareAtPrice;
  return endsAt.isAfter(DateTime.now()) ? compareAtPrice : null;
}
