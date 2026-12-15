import 'entities/home_category_entity.dart';

// Same rules as the website (CAT1): the server sends every category in the
// admin's order; the home page shows the main ones, and a category's products
// page shows the subcategories around it.

/// The main categories (no parent), in the order the server sent them.
List<HomeCategoryEntity> mainCategoriesOf(List<HomeCategoryEntity> all) =>
    all.where((c) => c.isMain).toList();

/// The categories right under [parentId] (at any level), in the server's order.
List<HomeCategoryEntity> subCategoriesOf(
  List<HomeCategoryEntity> all,
  String parentId,
) => all.where((c) => c.parentId == parentId).toList();

/// The categories to offer on the products page of [slug], at any level: its
/// own subcategories, or, when it has none, its sisters (itself included, so
/// the row shows where the customer is). Empty for a main category without
/// subcategories and for an unknown slug.
List<HomeCategoryEntity> subCategoriesAround(
  List<HomeCategoryEntity> all,
  String slug,
) {
  final current = all.where((c) => c.slug == slug).firstOrNull;
  if (current == null) return const [];
  final children = subCategoriesOf(all, current.id);
  final parentId = current.parentId;
  if (children.isNotEmpty || parentId == null) return children;
  return subCategoriesOf(all, parentId);
}
