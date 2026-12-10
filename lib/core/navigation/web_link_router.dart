import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/products/presentation/pages/products_listing_page.dart';
import '../../l10n/app_localizations.dart';
import '../di/service_locator.dart';
import '../extensions/app_localizations_x.dart';
import '../utils/app_router.dart';

/// Opens a link set on the website (banner, home offer, notification) at the
/// same place in the app, so a tap goes where it goes on bs6a.com.
///
/// - Website paths ("/sales", "/productDetails/slug", "/storeProfile/slug",
///   "https://bs6a.com/...") open the matching app screen.
/// - A website page the app does not have opens on the website.
/// - Any other http(s) link (Instagram, WhatsApp...) opens outside the app.
abstract final class WebLinkRouter {
  static const String websiteOrigin = 'https://bs6a.com';
  static const Set<String> _websiteHosts = {'bs6a.com', 'www.bs6a.com'};

  /// The app screen for a website link, or null when it is not a website
  /// link the app knows (then [open] uses the browser).
  static WebLinkTarget? targetFor(String? link) {
    final uri = _parse(link);
    if (uri == null || !_isWebsite(uri)) return null;

    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    final first = segments.isEmpty ? '' : segments.first.toLowerCase();
    final slug = segments.length >= 2 ? Uri.decodeComponent(segments[1]) : '';
    final query = uri.queryParameters;

    switch (first) {
      case '':
      case 'home':
        return const WebLinkTarget(AppRoutes.mainNavigation, replace: true);
      case 'sales':
      case 'offers':
        return const WebLinkTarget(AppRoutes.products, salesList: true);
      case 'search':
        final text = (query['q'] ?? query['search'] ?? '').trim();
        return WebLinkTarget(
          AppRoutes.products,
          extra: ProductsListingArgs(search: text.isEmpty ? null : text),
        );
      case 'products':
      case 'product':
      case 'productdetails':
      case 'productdisplay':
        if (slug.isNotEmpty) {
          return WebLinkTarget(AppRoutes.productDetail, extra: slug);
        }
        final text = (query['search'] ?? query['q'] ?? '').trim();
        return WebLinkTarget(
          AppRoutes.products,
          extra: ProductsListingArgs(search: text.isEmpty ? null : text),
        );
      case 'stores':
      case 'store':
      case 'storeprofile':
      case 'productbystore':
      case 'storedisplay':
      case 'vendors':
        if (slug.isNotEmpty) {
          return WebLinkTarget(
            AppRoutes.products,
            extra: ProductsListingArgs(storeSlug: slug),
          );
        }
        return const WebLinkTarget(AppRoutes.stores);
      case 'category':
      case 'categories':
      case 'productbycategory':
        return WebLinkTarget(
          AppRoutes.products,
          extra: slug.isEmpty ? null : ProductsListingArgs(categorySlug: slug),
        );
      case 'coupons':
        return const WebLinkTarget(AppRoutes.coupons);
      case 'favorites':
        return const WebLinkTarget(AppRoutes.favorites);
      case 'basket':
      case 'cart':
        return const WebLinkTarget(AppRoutes.cart);
      case 'orders':
        return const WebLinkTarget(AppRoutes.orders);
      case 'addresses':
        return const WebLinkTarget(AppRoutes.addresses);
      case 'profileuser':
      case 'account':
        return const WebLinkTarget(AppRoutes.account);
      case 'customernotifications':
      case 'notifications':
        return const WebLinkTarget(AppRoutes.notifications);
      case 'faq':
        return const WebLinkTarget(AppRoutes.faq);
      case 'about':
      case 'ourvision':
        return const WebLinkTarget(AppRoutes.aboutUs);
      case 'contact':
      case 'support':
        return const WebLinkTarget(AppRoutes.contactUs);
      case 'register':
        final ref = (query['ref'] ?? '').trim().toUpperCase();
        return WebLinkTarget(
          AppRoutes.register,
          extra: ref.isEmpty ? null : ref,
        );
      case 'login':
        return const WebLinkTarget(AppRoutes.login);
    }
    return null;
  }

  /// Opens [link]. Returns false when there is nothing to open.
  static Future<bool> open(String? link, {BuildContext? context}) async {
    final uri = _parse(link);
    if (uri == null) return false;

    final target = targetFor(link);
    if (target != null) {
      // The screen's router when there is one (also in tests), else the app's.
      final router =
          (context != null && context.mounted
              ? GoRouter.maybeOf(context)
              : null) ??
          sl<GoRouter>();
      final extra = target.salesList ? _salesArgs(context) : target.extra;
      if (target.replace) {
        router.go(target.route);
      } else {
        router.push(target.route, extra: extra);
      }
      return true;
    }

    // A website page the app does not have, or another site: the browser.
    final external = _isWebsite(uri) && !uri.hasScheme
        ? Uri.parse('$websiteOrigin${uri.path.startsWith('/') ? '' : '/'}$uri')
        : uri;
    if (external.scheme != 'http' && external.scheme != 'https') return false;
    try {
      return await launchUrl(external, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static ProductsListingArgs _salesArgs(BuildContext? context) {
    final l10n = context == null ? null : AppLocalizations.of(context);
    final title =
        l10n?.pick(ar: 'العروض والخصومات', en: 'Offers & Discounts') ??
        'العروض والخصومات';
    return ProductsListingArgs(onSale: true, title: title);
  }

  static Uri? _parse(String? link) {
    final text = link?.trim() ?? '';
    if (text.isEmpty) return null;
    return Uri.tryParse(text);
  }

  /// A path ("/sales") or a bs6a.com address.
  static bool _isWebsite(Uri uri) {
    if (!uri.hasScheme) return uri.host.isEmpty;
    if (uri.scheme != 'http' && uri.scheme != 'https') return false;
    return _websiteHosts.contains(uri.host.toLowerCase());
  }
}

/// Where a website link goes in the app.
class WebLinkTarget {
  final String route;
  final Object? extra;

  /// Go there instead of opening it on top (the home page).
  final bool replace;

  /// The discounted products list (title in the user's language).
  final bool salesList;

  const WebLinkTarget(
    this.route, {
    this.extra,
    this.replace = false,
    this.salesList = false,
  });
}
