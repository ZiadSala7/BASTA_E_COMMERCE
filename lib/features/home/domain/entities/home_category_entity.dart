class HomeCategoryEntity {
  final String id;
  final String name;
  final String? nameEn;
  final String slug;
  final String description;
  final String? imageUrl;

  const HomeCategoryEntity({
    required this.id,
    required this.name,
    this.nameEn,
    required this.slug,
    required this.description,
    this.imageUrl,
  });

  /// U11 (CW-3): the English name when the app is in English and the admin set one, else Arabic.
  String localizedName(String localeName) {
    final en = nameEn?.trim() ?? '';
    return localeName.startsWith('en') && en.isNotEmpty ? en : name;
  }
}
