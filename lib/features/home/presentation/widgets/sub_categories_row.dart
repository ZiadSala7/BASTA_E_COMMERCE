import 'package:flutter/material.dart';

import '../../domain/entities/home_category_entity.dart';

/// A horizontal row of subcategory chips, like the website's category page:
/// under a main category it lists its subcategories, on a subcategory its
/// sisters. [selectedSlug] is highlighted. Nothing is shown when [items] is
/// empty.
class SubCategoriesRow extends StatelessWidget {
  final List<HomeCategoryEntity> items;
  final String? selectedSlug;
  final ValueChanged<HomeCategoryEntity> onTap;
  final EdgeInsetsGeometry padding;

  const SubCategoriesRow({
    super.key,
    required this.items,
    required this.onTap,
    this.selectedSlug,
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
  });

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final colorScheme = Theme.of(context).colorScheme;
    final language = Localizations.localeOf(context).languageCode;

    return SizedBox(
      height: 40,
      child: ListView.separated(
        key: const ValueKey('sub-categories-row'),
        scrollDirection: Axis.horizontal,
        padding: padding,
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = items[index];
          final selected = category.slug == selectedSlug;
          return Semantics(
            button: true,
            selected: selected,
            child: Material(
              color: selected ? colorScheme.primary : colorScheme.surface,
              shape: StadiumBorder(
                side: BorderSide(
                  color: selected
                      ? colorScheme.primary
                      : colorScheme.outlineVariant,
                ),
              ),
              child: InkWell(
                key: ValueKey('sub-category-${category.slug}'),
                customBorder: const StadiumBorder(),
                onTap: () => onTap(category),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      category.localizedName(language),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? colorScheme.onPrimary
                            : colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
