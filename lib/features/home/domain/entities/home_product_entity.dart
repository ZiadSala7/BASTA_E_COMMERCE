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

  /// How many variants the list sent (0 when it sent none). With more than
  /// one, the customer must choose on the product page (APP-6).
  final int variantCount;

  /// The variants cost different amounts: [price] is the cheapest and the
  /// card says "from" (U1 / V-34).
  final bool hasPriceRange;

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
    this.variantCount = 0,
    this.hasPriceRange = false,
  });

  bool get needsVariantChoice => variantCount > 1;

  bool get hasDiscount =>
      price != null && compareAtPrice != null && compareAtPrice! > price!;
}
