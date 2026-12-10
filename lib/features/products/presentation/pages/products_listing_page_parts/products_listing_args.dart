part of '../products_listing_page.dart';

class ProductsListingArgs {
  final String? categorySlug;
  final String? storeSlug;
  final String? title;

  /// Discounted products only (the website's /sales page).
  final bool onSale;

  /// Opens the list already searched for this text (the website's /search?q=).
  final String? search;

  const ProductsListingArgs({
    this.categorySlug,
    this.storeSlug,
    this.title,
    this.onSale = false,
    this.search,
  });
}
