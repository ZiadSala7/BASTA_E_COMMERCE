import '../../domain/entities/product_entity.dart';

/// One choice the customer makes, e.g. "المقاس" with S / M / L.
class VariantOption {
  const VariantOption(this.name, this.values);

  /// The attribute name exactly as the vendor typed it ("المقاس", "size").
  final String name;
  final List<String> values;
}

/// The choices of a product with variants, read from the variants'
/// attributes whatever their names are (APP-5): vendors can type any
/// attribute name in the dashboard ("المقاس", "Size", "اللون", "Material").
class ProductVariantOptions {
  ProductVariantOptions(this.variants);

  final List<ProductVariantEntity> variants;

  /// Attribute names in the order they first appear, with their values in
  /// the order of the variants. Empty values are skipped.
  late final List<VariantOption> options = () {
    final byName = <String, List<String>>{};
    for (final variant in variants) {
      for (final entry in variant.attributes.entries) {
        final name = entry.key.trim();
        final value = attributeValue(entry.value);
        if (name.isEmpty || value.isEmpty) continue;
        final values = byName.putIfAbsent(name, () => <String>[]);
        if (!values.contains(value)) values.add(value);
      }
    }
    return [
      for (final entry in byName.entries) VariantOption(entry.key, entry.value),
    ];
  }();

  /// Several variants that differ in nothing the customer can see (no
  /// attributes): they are offered one by one ("خيار 1", "خيار 2"...).
  bool get needsPlainChoice => variants.length > 1 && options.isEmpty;

  /// True when the customer has something to choose.
  bool get hasChoice => variants.length > 1;

  /// The attributes of [variant], trimmed, as shown to the customer.
  static Map<String, String> selectionOf(ProductVariantEntity? variant) {
    if (variant == null) return const {};
    final selection = <String, String>{};
    for (final entry in variant.attributes.entries) {
      final name = entry.key.trim();
      final value = attributeValue(entry.value);
      if (name.isNotEmpty && value.isNotEmpty) selection[name] = value;
    }
    return selection;
  }

  static String attributeValue(Object? value) => value?.toString().trim() ?? '';

  bool _matches(ProductVariantEntity variant, Map<String, String> selection) {
    final own = selectionOf(variant);
    for (final entry in selection.entries) {
      if (own[entry.key] != entry.value) return false;
    }
    return true;
  }

  /// The variant with exactly [selection], or null.
  ProductVariantEntity? variantFor(Map<String, String> selection) {
    for (final variant in variants) {
      if (_matches(variant, selection)) return variant;
    }
    return null;
  }

  /// The variant after the customer picks [value] for [name]: keeps the other
  /// choices when such a variant exists, otherwise the best variant with that
  /// value (in stock first, then cheapest).
  ProductVariantEntity? select(
    Map<String, String> current,
    String name,
    String value,
  ) {
    final wanted = {...current, name: value};
    final exact = variantFor(wanted);
    if (exact != null) return exact;
    final withValue = variants
        .where((variant) => _matches(variant, {name: value}))
        .toList();
    return bestOf(withValue);
  }

  /// Whether a variant with [value] for [name] (and the other current
  /// choices, when possible) can be bought.
  bool isAvailable(Map<String, String> current, String name, String value) {
    final variant = select(current, name, value);
    return variant != null && !variant.isOutOfStock;
  }

  /// The variant shown first: the server's `defaultVariantId` (U1: cheapest
  /// in stock), else the cheapest in stock, else the first one.
  static ProductVariantEntity? defaultOf(
    List<ProductVariantEntity> variants, {
    String? defaultVariantId,
  }) {
    if (variants.isEmpty) return null;
    final id = defaultVariantId?.trim() ?? '';
    if (id.isNotEmpty) {
      for (final variant in variants) {
        if (variant.id == id) return variant;
      }
    }
    return bestOf(variants);
  }

  /// In stock before out of stock, then the lowest price; ties keep the
  /// server's order.
  static ProductVariantEntity? bestOf(List<ProductVariantEntity> variants) {
    if (variants.isEmpty) return null;
    final inStock = variants.where((variant) => !variant.isOutOfStock).toList();
    final pool = inStock.isNotEmpty ? inStock : variants;
    var best = pool.first;
    for (final variant in pool.skip(1)) {
      if (variant.price > 0 &&
          (best.price <= 0 || variant.price < best.price)) {
        best = variant;
      }
    }
    return best;
  }
}
