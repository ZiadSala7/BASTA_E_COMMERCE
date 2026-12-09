import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/account/presentation/pages/account_page.dart';
import '../widgets/app_drawer.dart';
import '../../features/account/presentation/pages/addresses_page.dart';
import '../../features/account/presentation/pages/drawer_info_page.dart';
import '../../features/account/presentation/pages/invite_friends_page.dart';
import '../../features/auth/presentation/cubits/auth_cubit.dart';
import '../../features/auth/presentation/models/auth_verification_args.dart';
import '../../features/auth/presentation/pages/forgot_password_page.dart';
import '../../features/auth/presentation/pages/login_page.dart';
import '../../features/auth/presentation/pages/register_page.dart';
import '../../features/auth/presentation/pages/reset_password_page.dart';
import '../../features/auth/presentation/pages/verification_page.dart';
import '../../features/cart/presentation/pages/cart_checkout_page.dart';
import '../../features/cart/presentation/pages/cart_page.dart';
import '../../features/coupons/presentation/pages/my_coupons_page.dart';
import '../../features/favorites/presentation/pages/favorites_page.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/home/presentation/pages/stores_listing_page.dart';
import '../../features/main/presentation/pages/main_navigation_page.dart';
import '../../features/notifications/domain/entities/app_notification_entity.dart';
import '../../features/notifications/presentation/pages/notification_details_page.dart';
import '../../features/notifications/presentation/pages/notifications_page.dart';
import '../../features/onboarding/presentation/pages/onboarding_page.dart';
import '../../features/orders/domain/entities/order_entity.dart';
import '../../features/orders/presentation/pages/order_details_page.dart';
import '../../features/orders/presentation/pages/orders_page.dart';
import '../../features/products/presentation/pages/product_detail_page.dart';
import '../../features/products/presentation/pages/products_listing_page.dart';
import '../../features/splash/presentation/pages/splash_page.dart';
import '../di/service_locator.dart';
import 'app_route_observer.dart';
import '../widgets/location_picker_page.dart';

abstract class AppRoutes {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String forgotPassword = '/auth/forgot-password';
  static const String resetPassword = '/auth/reset-password';
  static const String verification = '/auth/verification';
  static const String home = '/home';
  static const String mainNavigation = '/mainNavigation';
  static const String notifications = '/notifications';
  static const String notificationDetails = '/notification-details';
  static const String products = '/products';
  static const String stores = '/stores';
  static const String productDetail = '/product-detail';
  static const String checkout = '/checkout';
  static const String locationPicker = LocationPickerPage.routePath;
  static const String cart = '/cart';
  static const String account = '/account';
  static const String favorites = '/favorites';
  static const String orders = '/orders';
  static const String orderDetails = '/order-details';
  static const String addresses = '/addresses';
  static const String coupons = '/coupons';
  static const String inviteFriends = '/invite-friends';
  static const String privacyPolicy = '/privacy-policy';
  static const String aboutUs = '/about-us';
  static const String faq = '/faq';
  static const String contactUs = '/contact-us';
}

class AppRouter {
  static AppRouter? _instance;

  AppRouter._();

  static AppRouter get instance => _instance ??= AppRouter._();

  final AppRouteObserver routeObserver = AppRouteObserver();

  late final GoRouter router = GoRouter(
    initialLocation: AppRoutes.splash,
    observers: [routeObserver],
    routes: <RouteBase>[
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: const LoginPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        builder: (context, state) {
          final referralCode = state.extra is String
              ? state.extra as String
              : null;
          return BlocProvider(
            create: (_) => sl<AuthCubit>(),
            child: RegisterPage(initialReferralCode: referralCode),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.forgotPassword,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: const ForgotPasswordPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: ResetPasswordPage(
            arguments: state.extra as AuthPasswordResetArgs?,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.verification,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: VerificationPage(
            arguments:
                state.extra as AuthVerificationArgs? ??
                const AuthVerificationArgs.passwordReset(destination: ''),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: AppRoutes.mainNavigation,
        builder: (context, state) => const MainNavigationPage(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (context, state) => const NotificationsPage(),
      ),
      GoRoute(
        path: AppRoutes.notificationDetails,
        builder: (context, state) {
          final notification = state.extra;
          if (notification is! AppNotificationEntity) {
            return const NotificationsPage();
          }
          return NotificationDetailsPage(notification: notification);
        },
      ),
      GoRoute(
        path: AppRoutes.products,
        builder: (context, state) {
          final extra = state.extra;
          final args = extra is ProductsListingArgs
              ? extra
              : ProductsListingArgs(title: extra is String ? extra : null);

          return ProductsListingPage(args: args);
        },
      ),
      GoRoute(
        path: AppRoutes.stores,
        builder: (context, state) => const StoresListingPage(),
      ),
      GoRoute(
        path: AppRoutes.productDetail,
        builder: (context, state) {
          final extra = state.extra;
          final product = extra is ProductDetailArgs ? extra : null;
          final productId = product?.id ?? (extra is String ? extra : '');

          return ProductDetailPage(productId: productId, product: product);
        },
      ),
      GoRoute(
        path: AppRoutes.checkout,
        builder: (context, state) => const CartCheckoutPage(),
      ),
      GoRoute(
        path: AppRoutes.locationPicker,
        builder: (context, state) {
          final args = state.extra;
          if (args is! LocationPickerArgs) {
            return const LocationPickerPage(
              initialCenter: LocationPickerPage.defaultCenter,
            );
          }
          return LocationPickerPage(
            initialCenter: args.initialCenter,
            selectedLocation: args.selectedLocation,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.cart,
        builder: (context, state) =>
            CartPage(onStartShopping: () => context.push(AppRoutes.products)),
      ),
      GoRoute(
        path: AppRoutes.account,
        // APP-15: opened outside the main tabs, so it brings its own drawer.
        builder: (context, state) => Scaffold(
          drawer: const AppDrawer(),
          body: Builder(
            builder: (context) => AccountPage(
              onMenuPressed: () => Scaffold.of(context).openDrawer(),
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.favorites,
        builder: (context, state) => const FavoritesPage(),
      ),
      GoRoute(
        path: AppRoutes.orders,
        builder: (context, state) => const OrdersPage(),
      ),
      GoRoute(
        path: AppRoutes.orderDetails,
        builder: (context, state) {
          final extra = state.extra;
          if (extra is OrderEntity) {
            return OrderDetailsPage(orderId: extra.id, initialOrder: extra);
          } else if (extra is String) {
            return OrderDetailsPage(orderId: extra);
          }
          return const OrdersPage();
        },
      ),
      GoRoute(
        path: AppRoutes.addresses,
        builder: (context, state) => const AddressesPage(),
      ),
      GoRoute(
        path: AppRoutes.coupons,
        builder: (context, state) => const MyCouponsPage(),
      ),
      GoRoute(
        path: '/profileUser/coupons',
        redirect: (context, state) => AppRoutes.coupons,
      ),
      GoRoute(
        path: AppRoutes.inviteFriends,
        builder: (context, state) => const InviteFriendsPage(),
      ),
      GoRoute(
        path: AppRoutes.privacyPolicy,
        builder: (context, state) =>
            const DrawerInfoPage(type: DrawerInfoPageType.privacyPolicy),
      ),
      GoRoute(
        path: AppRoutes.aboutUs,
        builder: (context, state) =>
            const DrawerInfoPage(type: DrawerInfoPageType.aboutUs),
      ),
      GoRoute(
        path: AppRoutes.faq,
        builder: (context, state) =>
            const DrawerInfoPage(type: DrawerInfoPageType.faq),
      ),
      GoRoute(
        path: AppRoutes.contactUs,
        builder: (context, state) =>
            const DrawerInfoPage(type: DrawerInfoPageType.contactUs),
      ),
    ],
  );
}
