// U1 contract: the app follows the server's activePrice / isSaleActive / minPrice.
import 'package:busta/features/home/data/models/home_product_model.dart';
import 'package:busta/features/products/data/models/product_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('expired discount: card shows the regular price, no strike-through', () {
    final p = HomeProductModel.fromJson({
      'id': '1',
      'name': 'Mug',
      'price': '10.00',
      'compareAtPrice': '12.00',
      'activePrice': '12.00',
      'isSaleActive': false,
    });
    expect(p.price, 12);
    expect(p.compareAtPrice, isNull);
  });

  test('running discount keeps the old price to strike through', () {
    final p = HomeProductModel.fromJson({
      'id': '1',
      'name': 'Mug',
      'price': '10.00',
      'compareAtPrice': '12.00',
      'activePrice': '10.00',
      'isSaleActive': true,
      'activeCompareAtPrice': '12.00',
    });
    expect(p.price, 10);
    expect(p.compareAtPrice, 12);
  });

  test(
    'variants with different prices: card price is the cheapest, marked as a range',
    () {
      final p = HomeProductModel.fromJson({
        'id': '1',
        'name': 'Hoodie',
        'price': '22.00',
        'activePrice': '22.00',
        'minPrice': '20.00',
        'hasPriceRange': true,
      });
      expect(p.price, 20);
      expect(p.hasPriceRange, isTrue);
    },
  );

  test('older server without activePrice keeps the old behaviour', () {
    final p = HomeProductModel.fromJson({
      'id': '1',
      'name': 'Mug',
      'price': '10.00',
    });
    expect(p.price, 10);
    expect(p.hasPriceRange, isFalse);
  });

  test('product details use activePrice too', () {
    final p = ProductModel.fromJson({
      'id': '1',
      'name': 'Mug',
      'slug': 'mug',
      'price': '10.00',
      'compareAtPrice': '12.00',
      'activePrice': '12.00',
      'isSaleActive': false,
    });
    expect(p.price, 12);
    expect(p.compareAtPrice, isNull);
  });
}
