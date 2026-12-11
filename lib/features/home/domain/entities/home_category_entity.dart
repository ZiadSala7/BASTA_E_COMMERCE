class HomeCategoryEntity {
  final String id;
  final String name;
  final String? nameEn;
  final String slug;
  final String description;
  final String? imageUrl;

  /// The main category this one belongs to; null for a main category.
  final String? parentId;

  const HomeCategoryEntity({
    required this.id,
    required this.name,
    this.nameEn,
    required this.slug,
    required this.description,
    this.imageUrl,
    this.parentId,
  });

  /// U11 (CW-3): the English name when the app is in English and the admin set one, else Arabic.
  String localizedName(String localeName) {
    final en = nameEn?.trim() ?? '';
    return localeName.startsWith('en') && en.isNotEmpty ? en : name;
  }

  bool get isMain => parentId == null;
}
