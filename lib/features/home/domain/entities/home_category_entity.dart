class HomeCategoryEntity {
  final String id;
  final String name;
  final String slug;
  final String description;
  final String? imageUrl;

  const HomeCategoryEntity({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    this.imageUrl,
  });
}
