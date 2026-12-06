// Pins how each model turns API image paths into absolute URLs, so moving
// them onto the shared `resolveMediaUrl` helper cannot change behaviour.
import 'package:busta/core/api/api_keys.dart';
import 'package:busta/features/cart/data/models/cart_item_model.dart' as cart;
import 'package:busta/features/home/data/models/home_banner_model.dart';
import 'package:busta/features/home/data/models/home_category_model.dart';
import 'package:busta/features/home/data/models/home_product_model.dart';
import 'package:busta/features/home/data/models/home_store_model.dart';
import 'package:busta/features/home/presentation/widgets/home_featured_products_section.dart';
import 'package:busta/features/products/data/models/product_model.dart'
    as products;
import 'package:flutter_test/flutter_test.dart';

final String _base = ApiKeys.baseUrl.endsWith('/')
    ? ApiKeys.baseUrl.substring(0, ApiKeys.baseUrl.length - 1)
    : ApiKeys.baseUrl;

const _cdn = 'https://cdn.example.com/a.png';

void main() {
  group('HomeCategoryModel / HomeStoreModel', () {
    test('resolve, trim, and fall back to the snake_case key', () {
      expect(
        HomeCategoryModel.fromJson({'imageUrl': 'uploads/c.png'}).imageUrl,
        '$_base/uploads/c.png',
      );
      expect(
        HomeCategoryModel.fromJson({
          'imageUrl': '  ',
          'image_url': ' /uploads/c.png ',
        }).imageUrl,
        '$_base/uploads/c.png',
      );
      expect(HomeCategoryModel.fromJson({}).imageUrl, isNull);
      expect(HomeStoreModel.fromJson({'logo_url': _cdn}).logoUrl, _cdn);
      expect(HomeStoreModel.fromJson({'logoUrl': ''}).logoUrl, isNull);
    });
  });

  for (final entry in <String, String Function(Map<String, dynamic>)>{
    'HomeProductModel': (json) => HomeProductModel.fromJson(json).imageUrl,
    'HomeFeaturedProduct': (json) =>
        HomeFeaturedProduct.fromJson(json).imageUrl,
  }.entries) {
    final imageOf = entry.value;
    group(entry.key, () {
      test('resolves image_url / imageUrl', () {
        expect(
          imageOf({'image_url': '/uploads/p.png'}),
          '$_base/uploads/p.png',
        );
        expect(imageOf({'imageUrl': 'uploads/p.png'}), '$_base/uploads/p.png');
        expect(imageOf({'imageUrl': _cdn}), _cdn);
      });

      test('falls back to the first image object in images', () {
        expect(
          imageOf({
            'image_url': '',
            'images': [
              'ignored.png',
              {'imageUrl': '/uploads/first.png'},
              {'imageUrl': '/uploads/second.png'},
            ],
          }),
          '$_base/uploads/first.png',
        );
        expect(
          imageOf({
            'images': [
              {'url': '/uploads/p.png'},
            ],
          }),
          '',
        );
        expect(imageOf({}), '');
      });

      test('uses the value untrimmed', () {
        expect(
          imageOf({'imageUrl': ' /uploads/p.png'}),
          '$_base/ /uploads/p.png',
        );
      });
    });
  }

  group('HomeBannerModel', () {
    test('resolves imageUrl / image_url and keeps empty as empty', () {
      expect(
        HomeBannerModel.fromJson({'imageUrl': '/uploads/b.png'}).imageUrl,
        '$_base/uploads/b.png',
      );
      expect(
        HomeBannerModel.fromJson({'image_url': 'uploads/b.png'}).imageUrl,
        '$_base/uploads/b.png',
      );
      expect(HomeBannerModel.fromJson({'imageUrl': _cdn}).imageUrl, _cdn);
      expect(HomeBannerModel.fromJson({}).imageUrl, '');
      expect(HomeBannerModel.fromJson({'imageUrl': ''}).imageUrl, '');
      expect(
        HomeBannerModel.fromJson({'imageUrl': ' uploads/b.png'}).imageUrl,
        '$_base/ uploads/b.png',
      );
    });
  });

  group('cart models', () {
    test('ProductImageModel reads imageUrl / image_url / url / src', () {
      String imageOf(Map<String, dynamic> json) =>
          cart.ProductImageModel.fromJson(json).imageUrl;
      expect(imageOf({'imageUrl': '/uploads/i.png'}), '$_base/uploads/i.png');
      expect(imageOf({'image_url': 'uploads/i.png'}), '$_base/uploads/i.png');
      expect(imageOf({'url': _cdn}), _cdn);
      expect(imageOf({'src': '/uploads/s.png'}), '$_base/uploads/s.png');
      expect(imageOf({}), '');
      expect(
        imageOf({'imageUrl': ' /uploads/i.png'}),
        '$_base/ /uploads/i.png',
      );
    });

    test('CartItemModel resolves string images and a trimmed thumbnail', () {
      final withStrings = cart.CartItemModel.fromJson({
        'id': 'c1',
        'quantity': 1,
        'images': ['uploads/one.png', '', _cdn],
      });
      expect(withStrings.images.map((i) => i.imageUrl).toList(), [
        '$_base/uploads/one.png',
        _cdn,
      ]);
      expect(withStrings.imageUrl, '$_base/uploads/one.png');

      final withThumbnail = cart.CartItemModel.fromJson({
        'id': 'c2',
        'quantity': 1,
        'product': {'thumbnail': '  /uploads/thumb.png  '},
      });
      expect(withThumbnail.imageUrl, '$_base/uploads/thumb.png');
    });
  });

  group('products models', () {
    test('ProductImageModel trims and reads every image key', () {
      String imageOf(Map<String, dynamic> json) =>
          products.ProductImageModel.fromJson(json).imageUrl;
      expect(imageOf({'imageUrl': ' /uploads/i.png '}), '$_base/uploads/i.png');
      expect(imageOf({'image_url': 'uploads/i.png'}), '$_base/uploads/i.png');
      expect(imageOf({'url': _cdn}), _cdn);
      expect(imageOf({'src': '/uploads/s.png'}), '$_base/uploads/s.png');
      expect(imageOf({'image': 'uploads/g.png'}), '$_base/uploads/g.png');
      expect(imageOf({'imageUrl': '   '}), '');
      expect(imageOf({}), '');
    });

    test('ProductModel resolves string images, image objects and image', () {
      final product = products.ProductModel.fromJson({
        'data': {
          'id': 'p1',
          'name': 'x',
          'price': 1,
          'image': ' uploads/main.png ',
          'images': [
            ' uploads/one.png ',
            {'imageUrl': '/uploads/two.png'},
            {'imageUrl': '  '},
            '   ',
          ],
        },
      });
      expect(product.imageUrl, '$_base/uploads/main.png');
      expect(product.images, [
        '$_base/uploads/main.png',
        '$_base/uploads/one.png',
        '$_base/uploads/two.png',
      ]);
      expect(product.imagesList.map((i) => i.imageUrl).toList(), [
        '$_base/uploads/one.png',
        '$_base/uploads/two.png',
      ]);
    });
  });
}
