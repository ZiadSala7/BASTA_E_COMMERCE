import 'package:busta/core/widgets/products/product_card.dart';
import 'package:busta/features/home/data/models/home_product_model.dart';
import 'package:busta/features/products/presentation/pages/products_listing_page.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fake_api.dart';
import '../../helpers/fixtures.dart';
import '../../helpers/test_app.dart';

void main() {
  setUpAll(loadRealFonts);

  Map<String, dynamic> listBody(List<Map<String, dynamic>> items) => {
    'status': 'success',
    'data': items,
  };

  List<Map<String, dynamic>> productsRange(int from, int count) => [
    for (var i = from; i < from + count; i++)
      product(id: 'p$i', name: 'منتج $i', compareAtPrice: null),
  ];

  bool isProductsRequest(RequestOptions request) =>
      request.path.endsWith('api/products');

  List<RequestOptions> productRequests(FakeApi api) =>
      api.requests.where(isProductsRequest).toList();

  // A short first page makes the screen fetch page 2 on its own, so tests
  // about the first page ignore those follow-up requests.
  List<RequestOptions> firstPageRequests(FakeApi api) => productRequests(
    api,
  ).where((request) => '${request.queryParameters['page']}' == '1').toList();

  List<String> requestedPages(FakeApi api) => productRequests(
    api,
  ).map((request) => '${request.queryParameters['page']}').toList();

  List<String> shownTitles(WidgetTester tester) => tester
      .widgetList<ProductCard>(find.byType(ProductCard))
      .map((card) => card.title)
      .toList();

  int? gridItemCount(WidgetTester tester) {
    final grid = tester.widget<GridView>(find.byType(GridView));
    return (grid.childrenDelegate as SliverChildBuilderDelegate).childCount;
  }

  Future<void> scrollToEnd(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(GridView), const Offset(0, -4000));
      await settle(tester, frames: 4);
    }
  }

  group('search', () {
    testWidgets('typing searches on the server after a 400ms debounce', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.handler = (request) {
          if (!isProductsRequest(request)) {
            return FakeReply.json(200, emptyListBody());
          }
          final search = request.queryParameters['search'];
          if (search == 'شاحن') {
            // The server matches on more than the visible name, so a local
            // name filter would wrongly hide this result.
            return FakeReply.json(
              200,
              listBody([product(id: 'srv-1', name: 'كابل سريع')]),
            );
          }
          return FakeReply.json(200, productsBody());
        };

        await pumpPage(tester, const ProductsListingPage());
        await settle(tester);
        expect(firstPageRequests(api), hasLength(1));
        expect(
          firstPageRequests(api).single.queryParameters.containsKey('search'),
          isFalse,
        );

        await tester.enterText(find.byType(TextField), 'شا');
        await tester.pump(const Duration(milliseconds: 200));
        await tester.enterText(find.byType(TextField), 'شاحن');
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          firstPageRequests(api),
          hasLength(1),
          reason: 'still debouncing',
        );

        await tester.pump(const Duration(milliseconds: 150));
        await settle(tester);

        expect(
          firstPageRequests(api),
          hasLength(2),
          reason: 'one request only',
        );
        final query = firstPageRequests(api).last.queryParameters;
        expect(query['search'], 'شاحن');
        expect(query['page'], 1);
        expect(shownTitles(tester), ['كابل سريع']);
        await unmount(tester);
      });
    });

    testWidgets('clearing filters drops the server search', (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.handler = (request) {
          if (!isProductsRequest(request)) {
            return FakeReply.json(200, emptyListBody());
          }
          if (request.queryParameters.containsKey('search')) {
            return FakeReply.json(200, emptyListBody());
          }
          return FakeReply.json(200, productsBody());
        };

        await pumpPage(tester, const ProductsListingPage());
        await settle(tester);

        await tester.enterText(find.byType(TextField), 'غير موجود');
        await tester.pump(const Duration(milliseconds: 450));
        await settle(tester);
        expect(find.byType(ProductCard), findsNothing);

        await tester.tap(find.text('مسح الفلاتر').last);
        await settle(tester);

        final query = firstPageRequests(api).last.queryParameters;
        expect(query.containsKey('search'), isFalse);
        expect(query['page'], 1);
        expect(find.byType(ProductCard), findsNWidgets(2));
        await unmount(tester);
      });
    });
  });

  group('newest sort', () {
    test('reads createdAt or created_at, tolerating bad values', () {
      final camel = HomeProductModel.fromJson({
        ...product(),
        'createdAt': '2026-12-01T10:00:00.000Z',
      });
      final snake = HomeProductModel.fromJson({
        ...product(),
        'created_at': '2026-11-01T10:00:00.000Z',
      });
      final bad = HomeProductModel.fromJson({
        ...product(),
        'createdAt': 'not a date',
      });

      expect(camel.createdAt, DateTime.utc(2026, 12, 1, 10));
      expect(snake.createdAt, DateTime.utc(2026, 11, 1, 10));
      expect(bad.createdAt, isNull);
      expect(HomeProductModel.fromJson(product()).createdAt, isNull);
    });

    testWidgets('orders by createdAt, products without a date go last', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        Map<String, dynamic> dated(String id, String name, String? date) => {
          ...product(id: id, name: name, compareAtPrice: null),
          'createdAt': date,
        };
        api.handler = (request) {
          if (!isProductsRequest(request)) {
            return FakeReply.json(200, emptyListBody());
          }
          return FakeReply.json(
            200,
            listBody([
              // UUID-like ids sort the opposite way, so an id sort fails.
              dated('a-old', 'قديم', '2026-10-01T10:00:00.000Z'),
              dated('b-none', 'بدون تاريخ', null),
              dated('c-new', 'جديد', '2026-12-05T10:00:00.000Z'),
              {
                ...product(id: 'd-mid', name: 'وسط', compareAtPrice: null),
                'created_at': '2026-11-15T10:00:00.000Z',
              },
            ]),
          );
        };

        await pumpPage(tester, const ProductsListingPage());
        await settle(tester);

        expect(shownTitles(tester), ['جديد', 'وسط', 'قديم', 'بدون تاريخ']);
        await unmount(tester);
      });
    });

    testWidgets('without dates the server order is kept', (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.handler = (request) {
          if (!isProductsRequest(request)) {
            return FakeReply.json(200, emptyListBody());
          }
          return FakeReply.json(200, listBody(productsRange(0, 4)));
        };

        await pumpPage(tester, const ProductsListingPage());
        await settle(tester);

        expect(shownTitles(tester), ['منتج 0', 'منتج 1', 'منتج 2', 'منتج 3']);
        await unmount(tester);
      });
    });
  });

  group('load more', () {
    testWidgets('keeps loading when a page is bigger than the limit', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.handler = (request) {
          if (!isProductsRequest(request)) {
            return FakeReply.json(200, emptyListBody());
          }
          final page = '${request.queryParameters['page']}';
          return switch (page) {
            // The backend ignores `limit`: 25 items for limit=10.
            '1' => FakeReply.json(200, listBody(productsRange(0, 25))),
            '2' => FakeReply.json(200, listBody(productsRange(25, 5))),
            _ => FakeReply.json(200, emptyListBody()),
          };
        };

        await pumpPage(tester, const ProductsListingPage());
        await settle(tester);
        await scrollToEnd(tester);

        final pages = productRequests(
          api,
        ).map((request) => '${request.queryParameters['page']}').toList();
        expect(pages, containsAllInOrder(['1', '2', '3']));
        expect(find.text('منتج 29'), findsOneWidget);
        expect(gridItemCount(tester), 30);
        expect(pages.where((page) => page == '4'), isEmpty);
        await unmount(tester);
      });
    });

    testWidgets('stops when a page repeats the products already shown', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.handler = (request) {
          if (!isProductsRequest(request)) {
            return FakeReply.json(200, emptyListBody());
          }
          // Every page answers with the same products.
          return FakeReply.json(200, listBody(productsRange(0, 12)));
        };

        await pumpPage(tester, const ProductsListingPage());
        await settle(tester);
        await scrollToEnd(tester);
        await scrollToEnd(tester);

        final pages = productRequests(
          api,
        ).map((request) => '${request.queryParameters['page']}').toList();
        expect(pages, ['1', '2']);
        expect(gridItemCount(tester), 12, reason: 'no duplicates');
        await unmount(tester);
      });
    });
  });

  group('short first page', () {
    // Page 1 has 3 products, too few to scroll on any phone; [next] answers
    // page 2 and later.
    FakeApi serve(FakeApi api, FakeReply Function(String page) next) {
      api.handler = (request) {
        if (!isProductsRequest(request)) {
          return FakeReply.json(200, emptyListBody());
        }
        final page = '${request.queryParameters['page']}';
        if (page == '1') {
          return FakeReply.json(200, listBody(productsRange(0, 3)));
        }
        return next(page);
      };
      return api;
    }

    testWidgets('loads the next page without any scroll', (tester) async {
      await ignoringFontErrors(() async {
        final api = serve(
          await setUpTestApp(),
          (page) => page == '2'
              ? FakeReply.json(200, listBody(productsRange(3, 2)))
              : FakeReply.json(200, emptyListBody()),
        );

        await pumpPage(tester, const ProductsListingPage());
        await settle(tester);

        expect(requestedPages(api).take(2), ['1', '2']);
        expect(gridItemCount(tester), 5);
        expect(find.text('منتج 0'), findsOneWidget);
        await unmount(tester);
      });
    });

    testWidgets('an empty next page stops further requests', (tester) async {
      await ignoringFontErrors(() async {
        final api = serve(
          await setUpTestApp(),
          (_) => FakeReply.json(200, emptyListBody()),
        );

        await pumpPage(tester, const ProductsListingPage());
        await settle(tester);
        await settle(tester);

        expect(requestedPages(api), ['1', '2']);
        expect(gridItemCount(tester), 3);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        await unmount(tester);
      });
    });

    testWidgets('an error on the next page is readable and stops loading', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = serve(
          await setUpTestApp(),
          (_) => FakeReply.text(500, '<html>Internal Server Error</html>'),
        );

        await pumpPage(tester, const ProductsListingPage());
        await settle(tester);
        await settle(tester);

        expect(requestedPages(api), ['1', '2']);
        expect(
          find.text('الخدمة غير متاحة حالياً. حاول مرة أخرى بعد قليل.'),
          findsOneWidget,
        );
        expect(find.textContaining('DioException'), findsNothing);
        expect(find.textContaining('Exception'), findsNothing);
        expect(gridItemCount(tester), 3, reason: 'page 1 stays on screen');
        await unmount(tester);
      });
    });

    testWidgets('a failed connection on the first page is readable', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.handler = (request) => isProductsRequest(request)
            ? FakeReply.failure(DioExceptionType.connectionError)
            : FakeReply.json(200, emptyListBody());

        await pumpPage(tester, const ProductsListingPage());
        await settle(tester);

        expect(requestedPages(api), ['1']);
        expect(
          find.text('تعذر الاتصال بالخادم. تحقق من اتصال الإنترنت.'),
          findsOneWidget,
        );
        expect(find.textContaining('Exception'), findsNothing);
        await unmount(tester);
      });
    });
  });

  group('store categories', () {
    Map<String, dynamic> category(String slug, String name) => {
      'id': 'id-$slug',
      'name': name,
      'slug': slug,
    };

    testWidgets(
      "a store's page filters its products by the store's categories",
      (tester) async {
        await ignoringFontErrors(() async {
          final api = await setUpTestApp();
          api.handler = (request) {
            if (request.path.endsWith('api/stores/eg-1/categories')) {
              return FakeReply.json(
                200,
                listBody([
                  category('shoes', 'أحذية'),
                  category('electronics', 'إلكترونيات'),
                ]),
              );
            }
            if (!isProductsRequest(request)) {
              return FakeReply.json(200, emptyListBody());
            }
            if (request.queryParameters['category'] == 'electronics') {
              return FakeReply.json(
                200,
                listBody([product(id: 'tab', name: 'تابلت P11')]),
              );
            }
            return FakeReply.json(200, productsBody());
          };

          await pumpPage(
            tester,
            const ProductsListingPage(
              args: ProductsListingArgs(storeSlug: 'eg-1', title: 'متجر مصر'),
            ),
          );
          await settle(tester);

          expect(find.byKey(const ValueKey('store-categories-row')), findsOne);
          expect(find.text('الكل'), findsOneWidget);
          expect(find.text('أحذية'), findsOneWidget);
          expect(
            firstPageRequests(
              api,
            ).single.queryParameters.containsKey('category'),
            isFalse,
          );

          await tester.tap(find.text('إلكترونيات'));
          await settle(tester);
          final query = firstPageRequests(api).last.queryParameters;
          expect(query['category'], 'electronics');
          expect(query['store'], 'eg-1');
          expect(shownTitles(tester), ['تابلت P11']);

          await tester.tap(find.text('الكل'));
          await settle(tester);
          expect(
            firstPageRequests(api).last.queryParameters.containsKey('category'),
            isFalse,
          );
          await unmount(tester);
        });
      },
    );

    testWidgets('a store with one category shows no row', (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.handler = (request) {
          if (request.path.endsWith('api/stores/eg-1/categories')) {
            return FakeReply.json(200, listBody([category('shoes', 'أحذية')]));
          }
          if (!isProductsRequest(request)) {
            return FakeReply.json(200, emptyListBody());
          }
          return FakeReply.json(200, productsBody());
        };

        await pumpPage(
          tester,
          const ProductsListingPage(
            args: ProductsListingArgs(storeSlug: 'eg-1'),
          ),
        );
        await settle(tester);
        expect(
          find.byKey(const ValueKey('store-categories-row')),
          findsNothing,
        );
        await unmount(tester);
      });
    });
  });
}
