import 'package:busta/core/navigation/web_link_router.dart';
import 'package:busta/core/utils/app_router.dart';
import 'package:busta/features/home/presentation/widgets/home_offers_section.dart';
import 'package:busta/features/products/presentation/pages/products_listing_page.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WebLinkRouter.targetFor (website link -> app screen)', () {
    test('sales page -> discounted products list', () {
      final t = WebLinkRouter.targetFor('/sales')!;
      expect(t.route, AppRoutes.products);
      expect(t.salesList, isTrue);
    });

    test('product, store and category pages', () {
      expect(WebLinkRouter.targetFor('/productDetails/blue-shirt')!.extra, 'blue-shirt');
      final store = WebLinkRouter.targetFor('/storeProfile/nice-shop')!;
      expect((store.extra as ProductsListingArgs).storeSlug, 'nice-shop');
      final store2 = WebLinkRouter.targetFor('/stores/nice-shop/products')!;
      expect((store2.extra as ProductsListingArgs).storeSlug, 'nice-shop');
      final cat = WebLinkRouter.targetFor('/productByCategory/shoes')!;
      expect((cat.extra as ProductsListingArgs).categorySlug, 'shoes');
      expect(WebLinkRouter.targetFor('/stores')!.route, AppRoutes.stores);
    });

    test('full bs6a.com addresses work like paths', () {
      final t = WebLinkRouter.targetFor('https://www.bs6a.com/productDetails/abc?x=1')!;
      expect(t.route, AppRoutes.productDetail);
      expect(t.extra, 'abc');
    });

    test('search and register keep their query', () {
      final s = WebLinkRouter.targetFor('/search?q=phone')!;
      expect((s.extra as ProductsListingArgs).search, 'phone');
      final r = WebLinkRouter.targetFor('https://bs6a.com/register?ref=ab12')!;
      expect(r.route, AppRoutes.register);
      expect(r.extra, 'AB12');
    });

    test('account pages', () {
      expect(WebLinkRouter.targetFor('/coupons')!.route, AppRoutes.coupons);
      expect(WebLinkRouter.targetFor('/basket')!.route, AppRoutes.cart);
      expect(WebLinkRouter.targetFor('/favorites')!.route, AppRoutes.favorites);
    });

    test('other sites and unknown pages are not app screens', () {
      expect(WebLinkRouter.targetFor('https://instagram.com/bs6a'), isNull);
      expect(WebLinkRouter.targetFor('/vendorOrders'), isNull);
      expect(WebLinkRouter.targetFor(''), isNull);
      expect(WebLinkRouter.targetFor(null), isNull);
    });
  });

  group('parseHomeOffers', () {
    test('uses the uploaded images and the website default links', () {
      final slots = parseHomeOffers({
        'data': {
          'products': {'imageAr': '/uploads/home-offers/a.jpg', 'imageEn': null, 'link': null},
          'stores': {'imageAr': null, 'imageEn': null, 'link': '/stores'},
          'defaults': {
            'products': {'link': '/sales'},
            'stores': {'link': null},
          },
        },
      });
      expect(slots.map((s) => s.id), ['products', 'stores']);
      expect(slots[0].link, '/sales');
      expect(slots[0].imageFor(arabic: true), endsWith('/uploads/home-offers/a.jpg'));
      // Only the Arabic image uploaded: English shows it too (like the website).
      expect(slots[0].imageFor(arabic: false), endsWith('/uploads/home-offers/a.jpg'));
      expect(slots[1].link, '/stores');
      expect(slots[1].imageFor(arabic: true), isNull);
      expect(slots[1].defaultAsset(arabic: false), 'assets/images/offers/stores_en.webp');
    });

    test('nothing from the server: default cards, products -> sales', () {
      final slots = parseHomeOffers(null);
      expect(slots[0].link, '/sales');
      expect(slots[1].link, isNull);
    });
  });
}
