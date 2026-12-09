// U11 (CW-3): categories and products carry an optional English category name.
import 'package:busta/features/home/data/models/home_category_model.dart';
import 'package:busta/features/products/data/models/product_model.dart';
import 'package:busta/features/products/presentation/models/product_detail_args.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('category English name', () {
    test('English app shows nameEn, Arabic app shows name', () {
      final category = HomeCategoryModel.fromJson({
        'id': '1',
        'name': 'الإلكترونيات',
        'nameEn': 'Electronics',
        'slug': 'electronics',
      });
      expect(category.localizedName('en'), 'Electronics');
      expect(category.localizedName('en_US'), 'Electronics');
      expect(category.localizedName('ar'), 'الإلكترونيات');
    });

    test(
      'without an English name (old server or not filled yet) the Arabic name is shown',
      () {
        for (final json in [
          {'id': '1', 'name': 'العطور', 'slug': 'perfum'},
          {'id': '1', 'name': 'العطور', 'nameEn': null, 'slug': 'perfum'},
          {'id': '1', 'name': 'العطور', 'nameEn': '  ', 'slug': 'perfum'},
        ]) {
          expect(
            HomeCategoryModel.fromJson(json).localizedName('en'),
            'العطور',
          );
        }
      },
    );

    test(
      'a product keeps categoryNameEn through the model, the cache and the detail args',
      () {
        final product = ProductModel.fromJson({
          'id': 'p1',
          'name': 'Watch',
          'slug': 'watch',
          'price': '20.00',
          'categoryName': 'الإلكترونيات',
          'categoryNameEn': 'Electronics',
          'categorySlug': 'electronics',
        });
        expect(product.category, 'الإلكترونيات');
        expect(product.categoryEn, 'Electronics');
        expect(
          ProductModel.fromJson(product.toJson()).categoryEn,
          'Electronics',
        );
        expect(ProductDetailArgs.fromEntity(product).categoryEn, 'Electronics');
      },
    );
  });
}
