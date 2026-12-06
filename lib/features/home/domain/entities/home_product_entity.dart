class HomeProductEntity {
  final String id;
  final String slug;
  final String name;
  final double? price;
  final double? compareAtPrice;
  final String imageUrl;
  final String? storeName;
  final String? storeSlug;

  /// When the product was created, if the server sent it. Used by the
  /// "newest" sort; products without a date sort last.
  final DateTime? createdAt;

  const HomeProductEntity({
    required this.id,
    this.slug = '',
    required this.name,
    required this.price,
    required this.compareAtPrice,
    required this.imageUrl,
    this.storeName,
    this.storeSlug,
    this.createdAt,
  });

  bool get hasDiscount =>
      price != null && compareAtPrice != null && compareAtPrice! > price!;
}
