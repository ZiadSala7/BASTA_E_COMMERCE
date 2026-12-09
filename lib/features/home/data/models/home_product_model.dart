import '../../../../core/utils/discount_helper.dart';
import '../../../../core/utils/media_url.dart';
import '../../domain/entities/home_product_entity.dart';

class HomeProductModel extends HomeProductEntity {
  const HomeProductModel({
    required super.id,
    super.slug = '',
    required super.name,
    required super.price,
    required super.compareAtPrice,
    required super.imageUrl,
    super.storeName,
    super.storeSlug,
    super.createdAt,
    super.variantCount,
    super.hasPriceRange,
  });

  factory HomeProductModel.fromJson(Map<String, dynamic> json) {
    return HomeProductModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      name: (json['name'] ?? json['title'] ?? '').toString(),
      price: json['hasPriceRange'] == true
          ? _numberFromJson(json['minPrice']) ??
                serverActivePrice(json, _numberFromJson(json['price']))
          : serverActivePrice(json, _numberFromJson(json['price'])),
      hasPriceRange: json['hasPriceRange'] == true,
      compareAtPrice: json['hasPriceRange'] == true
          ? null
          : serverCompareAtPrice(
              json,
              activeCompareAtPrice(
                _numberFromJson(
                  json['compareAtPrice'] ??
                      json['compare_at_price'] ??
                      json['oldPrice'],
                ),
                json['discountEndDate'] ?? json['discount_end_date'],
              ),
            ),
      imageUrl: _imageUrlFromJson(json),
      storeName: _nullableText(json['storeName'] ?? json['store_name']),
      storeSlug: _nullableText(json['storeSlug'] ?? json['store_slug']),
      createdAt: _dateFromJson(json['createdAt'] ?? json['created_at']),
      variantCount: json['variants'] is List
          ? (json['variants'] as List).length
          : 0,
    );
  }

  static double? _numberFromJson(Object? value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static DateTime? _dateFromJson(Object? value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString().trim());
  }

  static String? _nullableText(Object? value) {
    final text = value?.toString().trim();
    return text == null || text.isEmpty ? null : text;
  }

  static String _imageUrlFromJson(Map<String, dynamic> json) {
    final directUrl = resolveMediaUrl(
      json['image_url'] ?? json['imageUrl'],
      trim: false,
    );
    if (directUrl != null) return directUrl;

    final images = json['images'];
    if (images is List && images.isNotEmpty) {
      final firstImage = images.whereType<Map>().firstOrNull;
      final imageUrl = resolveMediaUrl(firstImage?['imageUrl'], trim: false);
      if (imageUrl != null) return imageUrl;
    }

    return '';
  }
}
