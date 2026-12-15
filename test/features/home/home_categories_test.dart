import 'package:busta/features/home/data/models/home_category_model.dart';
import 'package:busta/features/home/domain/category_tree.dart';
import 'package:busta/features/home/presentation/pages/home_page.dart';
import 'package:busta/features/products/presentation/pages/products_listing_page.dart';
import 'package:flutter/material.dart';
import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/test_app.dart';

// CAT1 in the app, as on the website: the home page shows main categories
// only (server order = admin's order); subcategories show under a chosen main
// category and on a category's products page.

Map<String, dynamic> _cat(
  String id,
  String name,
  String slug, [
  String? parentId,
]) => {
  'id': id,
  'name': name,
  'slug': slug,
  'description': '',
  'imageUrl': null,
  'parentId': parentId,
};

final _tree = {
  'status': 'success',
  'data': [
    _cat('sport', 'ملابس رياضية', 'sportswear'),
    _cat('el', 'الإلكترونيات', 'electronics'),
    _cat('ph', 'هواتف', 'phones', 'el'),
    _cat('lap', 'لابتوبات', 'laptops', 'el'),
    _cat('run', 'أحذية جري', 'running', 'sport'),
  ],
};

List<HomeCategoryModel> _models() => (_tree['data'] as List)
    .map((j) => HomeCategoryModel.fromJson(j as Map<String, dynamic>))
    .toList();

void main() {
  setUpAll(loadRealFonts);

  group('category tree', () {
    test('parentId is read; empty or missing means a main category', () {
      expect(
        HomeCategoryModel.fromJson(_cat('a', 'a', 'a', 'p')).parentId,
        'p',
      );
      expect(HomeCategoryModel.fromJson(_cat('a', 'a', 'a')).isMain, isTrue);
      expect(
        HomeCategoryModel.fromJson({
          ..._cat('a', 'a', 'a'),
          'parentId': '',
        }).isMain,
        isTrue,
      );
      expect(
        HomeCategoryModel.fromJson({
          'id': 'a',
          'name': 'a',
          'slug': 'a',
          'parent_id': 'p',
        }).parentId,
        'p',
      );
    });

    test('a subcategory with its own subcategories offers those, in order', () {
      final all = [
        ..._models(),
        HomeCategoryModel.fromJson(_cat('c', 'أغطية', 'cases', 'ph')),
        HomeCategoryModel.fromJson(_cat('b', 'شواحن', 'chargers', 'ph')),
      ];
      List<String> around(String slug) =>
          subCategoriesAround(all, slug).map((c) => c.slug).toList();
      expect(around('electronics'), ['phones', 'laptops']);
      expect(around('phones'), ['cases', 'chargers']);
      expect(around('chargers'), ['cases', 'chargers']);
      expect(around('laptops'), ['phones', 'laptops']);
    });

    test('main categories keep the server order', () {
      expect(mainCategoriesOf(_models()).map((c) => c.slug), [
        'sportswear',
        'electronics',
      ]);
    });

    test(
      'a main category offers its subcategories, a subcategory its sisters',
      () {
        final all = _models();
        expect(subCategoriesAround(all, 'electronics').map((c) => c.slug), [
          'phones',
          'laptops',
        ]);
        expect(subCategoriesAround(all, 'laptops').map((c) => c.slug), [
          'phones',
          'laptops',
        ]);
        expect(subCategoriesAround(all, 'unknown'), isEmpty);
        expect(subCategoriesAround([all.first], 'sportswear'), isEmpty);
      },
    );
  });

  testWidgets(
    'home: main categories only; choosing one shows its subcategories',
    (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.routes({
          'GET api/categories': FakeReply.json(200, _tree),
        }, fallback: FakeReply.json(200, emptyListBody()));

        await pumpPage(tester, const HomePage());
        await settle(tester);

        expect(find.text('الإلكترونيات'), findsWidgets);
        expect(find.text('ملابس رياضية'), findsWidgets);
        expect(find.text('هواتف'), findsNothing);
        expect(find.byKey(const ValueKey('sub-categories-row')), findsNothing);

        await tester.tap(find.text('الإلكترونيات').first);
        await settle(tester);

        expect(
          find.byKey(const ValueKey('sub-category-phones')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sub-category-laptops')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sub-category-running')),
          findsNothing,
        );
        // The main category's products are asked for (the server adds its subcategories').
        expect(
          api.requests
              .where((r) => r.path.endsWith('api/products'))
              .last
              .queryParameters['category'],
          'electronics',
        );

        await tester.tap(find.byKey(const ValueKey('sub-category-phones')));
        await settle(tester);
        expect(find.text('route:/products'), findsOneWidget);
        await unmount(tester);
      });
    },
  );

  testWidgets(
    'products page of a subcategory shows its sisters, itself selected',
    (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.routes({
          'GET api/categories': FakeReply.json(200, _tree),
        }, fallback: FakeReply.json(200, emptyListBody()));

        await pumpPage(
          tester,
          const ProductsListingPage(
            args: ProductsListingArgs(
              categorySlug: 'laptops',
              title: 'لابتوبات',
            ),
          ),
        );
        await settle(tester);

        expect(
          find.byKey(const ValueKey('sub-category-phones')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('sub-category-laptops')),
          findsOneWidget,
        );
        final selected = tester.getSemantics(
          find.byKey(const ValueKey('sub-category-laptops')),
        );
        expect(selected.flagsCollection.isSelected, Tristate.isTrue);
        await unmount(tester);
      });
    },
  );

  testWidgets(
    'products page without a category asks for no categories and shows no row',
    (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.handler = (_) => FakeReply.json(200, emptyListBody());

        await pumpPage(tester, const ProductsListingPage());
        await settle(tester);

        expect(find.byKey(const ValueKey('sub-categories-row')), findsNothing);
        expect(
          api.requests.where((r) => r.path.endsWith('api/categories')),
          isEmpty,
        );
        await unmount(tester);
      });
    },
  );
}
