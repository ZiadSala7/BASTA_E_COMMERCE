import 'entities/home_category_entity.dart';

// Same rules as the website (CAT1): the server sends every category in the
// admin's order; the home page shows the main ones, and a category's products
// page shows the subcategories around it.

/// The main categories (no parent), in the order the server sent them.
List<HomeCategoryEntity> mainCategoriesOf(List<HomeCategoryEntity> all) =>
    all.where((c) => c.isMain).toList();

/// The subcategories of the main category [parentId], in the server's order.
List<HomeCategoryEntity> subCategoriesOf(
  List<HomeCategoryEntity> all,
  String parentId,
) => all.where((c) => c.parentId == parentId).toList();

/// The subcategories to offer on the products page of [slug]: a main
/// category's own subcategories, or a subcategory's sisters (itself included,
/// so the row shows where the customer is). Empty when there are none or the
/// slug is unknown.
List<HomeCategoryEntity> subCategoriesAround(
  List<HomeCategoryEntity> all,
  String slug,
) {
  final current = all.where((c) => c.slug == slug).firstOrNull;
  if (current == null) return const [];
  final parentId = current.parentId ?? current.id;
  return subCategoriesOf(all, parentId);
}
