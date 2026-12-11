class HomeCategoryEntity {
  final String id;
  final String name;
  final String slug;
  final String description;
  final String? imageUrl;

  /// The main category this one belongs to; null for a main category.
  final String? parentId;

  const HomeCategoryEntity({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    this.imageUrl,
    this.parentId,
  });

  bool get isMain => parentId == null;
}
