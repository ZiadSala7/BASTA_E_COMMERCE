import 'package:busta/core/utils/discount_helper.dart';
import 'package:busta/features/home/data/models/home_banner_model.dart';
import 'package:busta/features/home/data/models/home_product_model.dart';
import 'package:busta/features/products/data/models/product_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final past = DateTime.now().subtract(const Duration(hours: 3)).toUtc();
  final future = DateTime.now().add(const Duration(days: 3)).toUtc();

  test('keeps compareAtPrice while the discount is running', () {
    expect(activeCompareAtPrice(35, future.toIso8601String()), 35);
    expect(activeCompareAtPrice(35, null), 35);
  });

  test('drops compareAtPrice once discountEndDate has passed', () {
    expect(activeCompareAtPrice(35, past.toIso8601String()), isNull);
  });

  test('home product card hides an expired discount (live API shape)', () {
    final product = HomeProductModel.fromJson({
      'id': 'p1',
      'name': 'ساعه',
      'price': '25.00',
      'compareAtPrice': '35.00',
      'discountEndDate': past.toIso8601String(),
      'images': [
        {'imageUrl': '/uploads/products/a.png'},
      ],
    });
    expect(product.compareAtPrice, isNull);
    expect(product.hasDiscount, isFalse);
  });

  test('product details hide expired discounts on product and variants', () {
    final product = ProductModel.fromJson({
      'data': {
        'id': 'p1',
        'name': 'ساعه',
        'price': '25.00',
        'compareAtPrice': '35.00',
        'discountEndDate': past.toIso8601String(),
        'variants': [
          {
            'id': 'v1',
            'price': '25.00',
            'compareAtPrice': '35.00',
            'discountEndDate': past.toIso8601String(),
            'stockQuantity': 1,
          },
        ],
      },
    });
    expect(product.compareAtPrice, isNull);
    expect(product.variants.single.compareAtPrice, isNull);
  });

  test('banner reads linkUrl, which is what the API returns', () {
    final banner = HomeBannerModel.fromJson({
      'id': 'b1',
      'imageUrl': '/uploads/banners/b.jpg',
      'linkUrl': '/products/rtx-4090',
    });
    expect(banner.targetUrl, '/products/rtx-4090');
    expect(banner.imageUrl, startsWith('https://'));
  });

  test('banner with null linkUrl has no target', () {
    final banner = HomeBannerModel.fromJson({
      'id': 'b1',
      'imageUrl': '/uploads/banners/b.jpg',
      'linkUrl': null,
    });
    expect(banner.targetUrl, isNull);
  });
}
