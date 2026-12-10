import 'package:busta/core/api/api_keys.dart';
import 'package:busta/features/home/data/models/home_category_model.dart';
import 'package:busta/features/home/data/models/home_store_model.dart';
import 'package:busta/features/home/presentation/pages/home_page.dart';
import 'package:busta/features/home/presentation/pages/stores_listing_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/test_app.dart';

String _absolute(String path) {
  final base = ApiKeys.baseUrl.endsWith('/')
      ? ApiKeys.baseUrl.substring(0, ApiKeys.baseUrl.length - 1)
      : ApiKeys.baseUrl;
  return '$base$path';
}

Map<String, dynamic> _storesWithLogo() {
  final body = storesBody();
  (body['data'] as List).first['logoUrl'] = '/uploads/stores/blue.png';
  return body;
}

Finder _networkImage(String url) => find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is NetworkImage &&
      (widget.image as NetworkImage).url == url,
);

void main() {
  group('category imageUrl parsing', () {
    test('a relative path is joined onto the API base url', () {
      final data = (categoriesBody()['data'] as List).first;
      final category = HomeCategoryModel.fromJson(
        Map<String, dynamic>.from(data as Map),
      );
      expect(
        category.imageUrl,
        _absolute('/uploads/categories/category-1.jpg'),
      );
    });

    test('null, missing or blank becomes null', () {
      final data = (categoriesBody()['data'] as List)[1];
      expect(
        HomeCategoryModel.fromJson(
          Map<String, dynamic>.from(data as Map),
        ).imageUrl,
        isNull,
      );
      expect(HomeCategoryModel.fromJson({'id': '1'}).imageUrl, isNull);
      expect(
        HomeCategoryModel.fromJson({'id': '1', 'imageUrl': '  '}).imageUrl,
        isNull,
      );
    });

    test('image_url is read too, and absolute urls are kept', () {
      expect(
        HomeCategoryModel.fromJson({'image_url': 'uploads/c.jpg'}).imageUrl,
        _absolute('/uploads/c.jpg'),
      );
      expect(
        HomeCategoryModel.fromJson({
          'imageUrl': 'https://cdn.example.com/c.jpg',
        }).imageUrl,
        'https://cdn.example.com/c.jpg',
      );
      expect(
        HomeCategoryModel.fromJson({
          'imageUrl': '',
          'image_url': '/uploads/c.jpg',
        }).imageUrl,
        _absolute('/uploads/c.jpg'),
      );
    });
  });

  group('store logoUrl parsing', () {
    test('a relative path is joined onto the API base url', () {
      final data = (_storesWithLogo()['data'] as List).first;
      final store = HomeStoreModel.fromJson(
        Map<String, dynamic>.from(data as Map),
      );
      expect(store.logoUrl, _absolute('/uploads/stores/blue.png'));
    });

    test('null logo from the server becomes null', () {
      final data = (storesBody()['data'] as List).first;
      expect(
        HomeStoreModel.fromJson(Map<String, dynamic>.from(data as Map)).logoUrl,
        isNull,
      );
    });

    test('logo_url is read too, and absolute urls are kept', () {
      expect(
        HomeStoreModel.fromJson({'logo_url': '/uploads/s.png'}).logoUrl,
        _absolute('/uploads/s.png'),
      );
      expect(
        HomeStoreModel.fromJson({
          'logoUrl': 'http://cdn.example.com/s.png',
        }).logoUrl,
        'http://cdn.example.com/s.png',
      );
    });
  });

  group('broken images fall back to icons', () {
    setUpAll(loadRealFonts);

    // flutter_test answers every real HTTP request with 400, so each
    // Image.network below fails to load, like a broken link on a phone.
    testWidgets('home page: category image and store logo', (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.routes({
          'GET api/categories': FakeReply.json(200, categoriesBody()),
          'GET api/stores': FakeReply.json(200, _storesWithLogo()),
        }, fallback: FakeReply.json(200, emptyListBody()));

        await pumpPage(tester, const HomePage());
        await settle(tester);

        expect(
          _networkImage(_absolute('/uploads/categories/category-1.jpg')),
          findsOneWidget,
        );
        // The stores are below the offer cards: scroll down to them.
        final storeLogo = _networkImage(_absolute('/uploads/stores/blue.png'));
        for (var i = 0; i < 10 && storeLogo.evaluate().isEmpty; i++) {
          await tester.drag(
            find.byType(Scrollable).first,
            const Offset(0, -250),
          );
          await tester.pump();
        }
        await settle(tester);
        expect(
          _networkImage(_absolute('/uploads/stores/blue.png')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        // electronics icon stands in for the failed category image
        expect(find.byIcon(Icons.devices_rounded), findsOneWidget);
        // both stores show the storefront icon: one failed, one has no logo
        expect(find.byIcon(Icons.storefront_outlined), findsNWidgets(2));
        await unmount(tester);
      });
    });

    testWidgets('stores listing: broken logo shows the storefront icon', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.routes({
          'GET api/stores': FakeReply.json(200, _storesWithLogo()),
        }, fallback: FakeReply.json(200, emptyListBody()));

        await pumpPage(tester, const StoresListingPage());
        await settle(tester);

        expect(
          _networkImage(_absolute('/uploads/stores/blue.png')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        expect(find.byIcon(Icons.storefront_outlined), findsNWidgets(2));
        await unmount(tester);
      });
    });
  });
}
