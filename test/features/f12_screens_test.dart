// F12 screens on the new backend contracts: reset/confirm send the email,
// account deletion asks for the password and explains a refusal, email
// changes ask for the password, customers cancel unshipped orders, the cart
// shows and removes the coupon saved on the server, and saved addresses come
// from /api/addresses.
import 'package:busta/core/di/service_locator.dart';
import 'package:busta/core/utils/app_router.dart';
import 'package:busta/features/account/data/datasources/saved_addresses_local_datasource.dart';
import 'package:busta/features/account/data/models/saved_address_model.dart';
import 'package:busta/features/account/presentation/pages/account_page.dart';
import 'package:busta/features/account/presentation/pages/addresses_page.dart';
import 'package:busta/features/account/presentation/widgets/edit_profile_sheet.dart';
import 'package:busta/features/auth/domain/entities/user_entity.dart';
import 'package:busta/features/auth/presentation/cubits/auth_cubit.dart';
import 'package:busta/features/auth/presentation/models/auth_verification_args.dart';
import 'package:busta/features/auth/presentation/pages/forgot_password_page.dart';
import 'package:busta/features/auth/presentation/pages/reset_password_page.dart';
import 'package:busta/features/auth/presentation/pages/verification_page.dart';
import 'package:busta/features/auth/presentation/widgets/auth_otp_input_row.dart';
import 'package:busta/features/auth/presentation/widgets/auth_primary_button.dart';
import 'package:busta/features/cart/presentation/pages/cart_checkout_page.dart';
import 'package:busta/features/cart/presentation/pages/cart_page.dart';
import 'package:busta/features/orders/domain/entities/order_entity.dart';
import 'package:busta/features/orders/presentation/pages/order_details_page.dart';
import 'package:busta/features/orders/presentation/pages/orders_page.dart';
import 'package:busta/l10n/app_localizations.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

import '../helpers/fake_api.dart';
import '../helpers/fixtures.dart';
import '../helpers/test_app.dart';

const Size _tall = Size(400, 2400);
const _uuid = '3f2c1d4e-5a6b-4c7d-8e9f-0a1b2c3d4e5f';

Widget _withAuth(Widget child) =>
    BlocProvider(create: (_) => sl<AuthCubit>(), child: child);

Map<String, dynamic> _bodyOf(FakeApi api, String method, String path) {
  final request = api.requests.lastWhere(
    (r) => r.method == method && r.path == path,
  );
  return Map<String, dynamic>.from(request.data as Map);
}

OrderEntity _order(String status) => OrderEntity(
  id: 'order-1',
  orderNumber: 'ORD-2026-0042',
  status: status,
  paymentStatus: 'PENDING',
  paymentMethod: 'COD',
  total: 53.5,
  shippingCost: 3.5,
  itemsCount: 2,
  createdAt: DateTime.utc(2026, 12, 1, 10),
  estimatedDeliveryAt: null,
  shippingAddress: const OrderAddressEntity(
    streetAddress: 'Rainbow St',
    city: 'Amman',
    state: 'Amman',
    country: 'Jordan',
  ),
  items: const [
    OrderItemEntity(
      id: 'oi-1',
      productId: 'p1',
      productName: 'ساعه',
      quantity: 2,
      priceAtPurchase: 25,
    ),
  ],
);

void main() {
  setUpAll(loadRealFonts);

  group('password reset and email confirmation send the email', () {
    testWidgets('forgot password hands the email to the reset screen', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp(signedIn: false);
        api.routes({
          'POST api/users/forgot-password': FakeReply.json(200, {
            'status': 'success',
            'data': {
              'message': 'If that email exists, a reset code has been sent.',
            },
          }),
          'POST api/users/reset-password': FakeReply.json(200, {
            'status': 'success',
            'data': {'message': 'Password reset successfully'},
          }),
        });
        tester.view.devicePixelRatio = 3;
        tester.view.physicalSize = _tall * 3;
        addTearDown(tester.view.reset);
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => _withAuth(const ForgotPasswordPage()),
            ),
            GoRoute(
              path: AppRoutes.resetPassword,
              builder: (_, state) => _withAuth(
                ResetPasswordPage(
                  arguments: state.extra as AuthPasswordResetArgs?,
                ),
              ),
            ),
            GoRoute(
              path: '/:rest(.*)',
              builder: (_, state) =>
                  Scaffold(body: Text('route:${state.uri.path}')),
            ),
          ],
        );
        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            locale: const Locale('ar'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        );
        await settle(tester);

        await tester.enterText(find.byType(TextFormField), 'Me@Example.com ');
        await tester.tap(find.byType(AuthPrimaryButton));
        await settle(tester);

        // The email is known: the reset screen asks only for code and
        // passwords; the vague "if that email exists" text is translated.
        expect(find.byType(ResetPasswordPage), findsOneWidget);
        expect(find.byType(TextFormField), findsNWidgets(3));
        expect(
          find.text(
            'إذا كان البريد الإلكتروني مسجلاً لدينا، فسيصلك رمز إعادة التعيين.',
          ),
          findsOneWidget,
        );

        final fields = find.byType(TextFormField);
        await tester.enterText(fields.at(0), '123456');
        await tester.enterText(fields.at(1), 'NewPass123');
        await tester.enterText(fields.at(2), 'NewPass123');
        await tester.tap(find.byType(AuthPrimaryButton));
        await settle(tester);

        expect(_bodyOf(api, 'POST', 'api/users/reset-password'), {
          'email': 'Me@Example.com',
          'token': '123456',
          'newPassword': 'NewPass123',
        });
        expect(find.text('route:${AppRoutes.login}'), findsOneWidget);
        await unmount(tester);
      });
    });

    testWidgets('the reset screen asks for the email when it has none', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp(signedIn: false);
        api.routes({
          'POST api/users/reset-password': FakeReply.json(400, {
            'status': 'error',
            'message': 'Invalid or expired token',
          }),
        });
        await pumpPage(
          tester,
          _withAuth(
            const ResetPasswordPage(
              arguments: AuthPasswordResetArgs(token: '654321'),
            ),
          ),
          screen: _tall,
        );
        await settle(tester);

        final fields = find.byType(TextFormField);
        expect(fields, findsNWidgets(4));
        await tester.enterText(fields.at(0), 'a@b.co');
        await tester.enterText(fields.at(2), 'NewPass123');
        await tester.enterText(fields.at(3), 'NewPass123');
        await tester.tap(find.byType(AuthPrimaryButton));
        await settle(tester);

        expect(_bodyOf(api, 'POST', 'api/users/reset-password'), {
          'email': 'a@b.co',
          'token': '654321',
          'newPassword': 'NewPass123',
        });
        expect(find.text('الرمز غير صحيح أو انتهت صلاحيته.'), findsOneWidget);
        await unmount(tester);
      });
    });

    testWidgets('confirming the email sends the email with the code', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp(signedIn: false);
        api.routes({
          'POST api/users/confirm-email': FakeReply.json(200, {
            'status': 'success',
            'data': {
              'message':
                  'Email confirmed successfully. Your account is now active.',
            },
          }),
        });
        await pumpPage(
          tester,
          _withAuth(
            const VerificationPage(
              arguments: AuthVerificationArgs.emailConfirmation(
                email: 'a@b.co',
              ),
            ),
          ),
          screen: _tall,
        );
        await settle(tester);

        await tester.enterText(
          find.descendant(
            of: find.byType(AuthOtpInputRow),
            matching: find.byType(TextField),
          ),
          '123456',
        );
        await tester.tap(find.byType(AuthPrimaryButton));
        await settle(tester);

        expect(_bodyOf(api, 'POST', 'api/users/confirm-email'), {
          'email': 'a@b.co',
          'token': '123456',
        });
        await unmount(tester);
      });
    });
  });

  group('account deletion', () {
    Future<FakeApi> openAccount(
      WidgetTester tester,
      FakeReply deleteReply,
    ) async {
      final api = await setUpTestApp();
      api.routes({
        'GET api/users/me': FakeReply.json(200, userBody()),
        'DELETE api/users/me': deleteReply,
      }, fallback: FakeReply.json(200, emptyListBody()));
      await pumpPage(
        tester,
        const AccountPage(),
        screen: const Size(400, 3000),
      );
      await settle(tester);
      return api;
    }

    Future<void> confirmWithPassword(WidgetTester tester, String pw) async {
      await tester.tap(find.text('حذف الحساب'));
      await settle(tester, frames: 4);
      await tester.enterText(
        find.byKey(const ValueKey('delete-account-password')),
        pw,
      );
      await tester.tap(find.text('نعم، حذف الحساب'));
      await settle(tester);
    }

    testWidgets('open orders: the refusal is readable and the user stays', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await openAccount(
          tester,
          FakeReply.json(409, {
            'status': 'error',
            'message':
                'Please wait until your open orders are delivered or cancelled before deleting your account.',
          }),
        );

        await confirmWithPassword(tester, 'Secret123');

        expect(_bodyOf(api, 'DELETE', 'api/users/me'), {
          'currentPassword': 'Secret123',
        });
        expect(
          find.text('لا يمكن حذف حسابك قبل توصيل طلباتك المفتوحة أو إلغائها.'),
          findsOneWidget,
        );
        expect(find.textContaining('route:'), findsNothing);
        expect(find.text('Test Customer'), findsWidgets);
        await unmount(tester);
      });
    });

    testWidgets('a wrong password is explained', (tester) async {
      await ignoringFontErrors(() async {
        await openAccount(
          tester,
          FakeReply.json(400, {
            'status': 'error',
            'message': 'Current password is incorrect.',
          }),
        );

        await confirmWithPassword(tester, 'nope');

        expect(find.text('كلمة المرور الحالية غير صحيحة.'), findsOneWidget);
        expect(find.textContaining('route:'), findsNothing);
        await unmount(tester);
      });
    });

    testWidgets('cancelling the dialog sends nothing', (tester) async {
      await ignoringFontErrors(() async {
        final api = await openAccount(
          tester,
          FakeReply.json(200, {'status': 'success'}),
        );

        await tester.tap(find.text('حذف الحساب'));
        await settle(tester, frames: 4);
        await tester.tap(find.text('إلغاء'));
        await settle(tester, frames: 4);

        expect(api.requests.where((r) => r.method == 'DELETE'), isEmpty);
        await unmount(tester);
      });
    });

    testWidgets('success signs out', (tester) async {
      await ignoringFontErrors(() async {
        final api = await openAccount(
          tester,
          FakeReply.json(200, {
            'status': 'success',
            'message': 'Your account has been deleted.',
          }),
        );

        await confirmWithPassword(tester, 'Secret123');

        expect(api.requests.where((r) => r.method == 'DELETE'), hasLength(1));
        expect(find.text('route:${AppRoutes.login}'), findsOneWidget);
        await unmount(tester);
      });
    });
  });

  testWidgets('changing the email asks for the current password', (
    tester,
  ) async {
    await ignoringFontErrors(() async {
      final api = await setUpTestApp();
      api.routes({
        'PATCH api/users/profile': FakeReply.json(200, {
          'status': 'success',
          'data': {
            'id': 'u1',
            'name': 'Test Customer',
            'email': 'new@example.com',
            'message':
                'Profile updated. Please check your new email to verify the address before logging in again.',
          },
        }),
      });
      await pumpPage(
        tester,
        _withAuth(
          const Scaffold(
            body: EditProfileSheet(
              user: UserEntity(
                id: 'u1',
                email: 'customer@example.com',
                name: 'Test Customer',
              ),
            ),
          ),
        ),
        screen: _tall,
      );
      await settle(tester, frames: 4);

      expect(find.text('كلمة المرور الحالية'), findsNothing);
      await tester.enterText(
        find.byType(TextFormField).at(2),
        'new@example.com',
      );
      await tester.pump();
      expect(find.text('كلمة المرور الحالية'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).at(3), 'Secret123');
      await tester.tap(find.byType(FilledButton));
      await settle(tester);

      expect(_bodyOf(api, 'PATCH', 'api/users/profile'), {
        'email': 'new@example.com',
        'currentPassword': 'Secret123',
      });
      await unmount(tester);
    });
  });

  group('customer order cancel', () {
    testWidgets('an unshipped order is cancelled after confirmation', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.routes({
          'POST api/orders/order-1/cancel': FakeReply.json(200, {
            'status': 'success',
            'message': 'Order cancelled successfully and inventory restored.',
            'data': {
              'id': 'order-1',
              'currentStatus': 'CANCELLED',
              'paymentStatus': 'PENDING',
              'paymentMethod': 'COD',
            },
          }),
        });
        await pumpPage(
          tester,
          OrderDetailsPage(orderId: 'order-1', initialOrder: _order('PLACED')),
          screen: const Size(400, 3000),
        );
        await settle(tester);

        await tester.tap(find.byKey(const ValueKey('cancel-order')));
        await settle(tester, frames: 4);
        expect(
          find.text('هل تريد إلغاء هذا الطلب؟ لا يمكن التراجع عن الإلغاء.'),
          findsOneWidget,
        );
        await tester.tap(find.text('نعم، ألغِ الطلب'));
        await settle(tester);

        expect(
          api.requests.where(
            (r) => r.method == 'POST' && r.path == 'api/orders/order-1/cancel',
          ),
          hasLength(1),
        );
        expect(api.requests.where((r) => r.path.contains('payments')), isEmpty);
        expect(find.text('ملغى'), findsWidgets);
        expect(find.byKey(const ValueKey('cancel-order')), findsNothing);
        await unmount(tester);
      });
    });

    testWidgets('a refusal (already shipped) is readable', (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.routes({
          'POST api/orders/order-1/cancel': FakeReply.json(409, {
            'status': 'error',
            'message': 'You cannot cancel this order after it has shipped.',
          }),
        });
        await pumpPage(
          tester,
          OrderDetailsPage(
            orderId: 'order-1',
            initialOrder: _order('PROCESSING'),
          ),
          screen: const Size(400, 3000),
        );
        await settle(tester);

        await tester.tap(find.byKey(const ValueKey('cancel-order')));
        await settle(tester, frames: 4);
        await tester.tap(find.text('نعم، ألغِ الطلب'));
        await settle(tester);

        expect(find.text('لا يمكن إلغاء الطلب بعد شحنه.'), findsOneWidget);
        expect(find.byKey(const ValueKey('cancel-order')), findsOneWidget);
        await unmount(tester);
      });
    });

    testWidgets('keeping the order sends nothing', (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        await pumpPage(
          tester,
          OrderDetailsPage(orderId: 'order-1', initialOrder: _order('PLACED')),
          screen: const Size(400, 3000),
        );
        await settle(tester);

        await tester.tap(find.byKey(const ValueKey('cancel-order')));
        await settle(tester, frames: 4);
        await tester.tap(find.text('تراجع'));
        await settle(tester, frames: 4);

        expect(api.requests.where((r) => r.method == 'POST'), isEmpty);
        await unmount(tester);
      });
    });

    for (final status in ['SHIPPED', 'PARTIALLY_SHIPPED', 'DELIVERED']) {
      testWidgets('no cancel button once $status', (tester) async {
        await ignoringFontErrors(() async {
          await setUpTestApp();
          await pumpPage(
            tester,
            OrderDetailsPage(orderId: 'order-1', initialOrder: _order(status)),
            screen: const Size(400, 3000),
          );
          await settle(tester);

          expect(find.byKey(const ValueKey('cancel-order')), findsNothing);
          await unmount(tester);
        });
      });
    }

    testWidgets('cancelled orders say so and are listed under All only', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.routes({
          'GET api/orders/me': FakeReply.json(200, {
            'status': 'success',
            'data': [
              {
                'id': 'order-2',
                'orderNumber': 'ORD-2026-0043',
                'totalAmount': 20,
                'currentStatus': 'CANCELLED',
                'paymentStatus': 'PENDING',
                'paymentMethod': 'COD',
                'createdAt': '2026-12-02T10:00:00.000Z',
              },
            ],
          }),
        });
        await pumpPage(tester, const OrdersPage(), screen: _tall);
        await settle(tester);

        expect(find.text('ملغى'), findsOneWidget);
        expect(find.text('قيد الانتظار'), findsOneWidget); // the tab only

        await tester.tap(find.text('قيد الانتظار'));
        await settle(tester);
        expect(find.text('ملغى'), findsNothing);
        await unmount(tester);
      });
    });
  });

  group('cart coupon saved on the server', () {
    void cartRoutes(FakeApi api, Map<String, dynamic> cart) => api.routes({
      'GET api/carts': FakeReply.json(200, cart),
      'DELETE api/carts/coupon': FakeReply.json(200, {
        'status': 'success',
        'message': 'Coupon removed',
        'data': {'appliedCoupon': null, 'discountAmount': 0},
      }),
      'POST api/carts/apply-coupon': FakeReply.json(400, {
        'status': 'error',
        'message':
            'This coupon has reached its maximum usage limit for your account.',
      }),
      'POST api/shipping/calculate': FakeReply.json(200, {
        'status': 'success',
        'data': {'city': 'Amman', 'shippingFee': 3.5},
      }),
    }, fallback: FakeReply.json(200, emptyListBody()));

    testWidgets('removing the coupon clears it on the server', (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        cartRoutes(api, cartBody(coupon: 'SAVE10', discount: 10));
        await pumpPage(tester, const CartPage(), screen: _tall);
        await settle(tester);
        expect(find.text('كوبون مطبّق: SAVE10'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('remove-coupon')));
        await settle(tester);

        expect(
          api.requests.where(
            (r) => r.method == 'DELETE' && r.path == 'api/carts/coupon',
          ),
          hasLength(1),
        );
        expect(find.textContaining('كوبون مطبّق'), findsNothing);
        expect(find.textContaining('خصم الكوبون'), findsNothing);

        await tester.tap(
          find.ancestor(
            of: find.byIcon(Icons.lock_outline_rounded),
            matching: find.byWidgetPredicate((w) => w is FilledButton),
          ),
        );
        await settle(tester);
        final checkout = tester.widget<CartCheckoutPage>(
          find.byType(CartCheckoutPage),
        );
        expect(checkout.couponCode, isNull);
        await unmount(tester);
      });
    });

    testWidgets('a saved coupon that stopped applying is explained', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        final data = Map<String, dynamic>.from(cartBody()['data'] as Map)
          ..['appliedCoupon'] = null
          ..['discountAmount'] = 0
          ..['finalTotal'] = 50
          ..['couponError'] = 'This coupon has expired';
        final cart = <String, dynamic>{'status': 'success', 'data': data};
        cartRoutes(api, cart);
        await pumpPage(tester, const CartPage(), screen: _tall);
        await settle(tester);

        expect(
          find.text('لم يعد الكوبون المحفوظ صالحاً: انتهت صلاحية هذا الكوبون.'),
          findsOneWidget,
        );
        expect(find.textContaining('خصم الكوبون'), findsNothing);
        await unmount(tester);
      });
    });

    testWidgets(
      'the per-account limit is readable and keeps the saved coupon',
      (tester) async {
        await ignoringFontErrors(() async {
          final api = await setUpTestApp();
          cartRoutes(api, cartBody(coupon: 'SAVE10', discount: 10));
          await pumpPage(tester, const CartPage(), screen: _tall);
          await settle(tester);

          await tester.enterText(find.byType(TextField), 'ONCE');
          await tester.tap(find.widgetWithText(FilledButton, 'تطبيق'));
          await settle(tester);

          expect(
            find.text('استخدمت هذا الكوبون الحد الأقصى المسموح لحسابك.'),
            findsOneWidget,
          );
          expect(find.text('كوبون مطبّق: SAVE10'), findsOneWidget);
          await unmount(tester);
        });
      },
    );
  });

  group('saved addresses page', () {
    testWidgets('lists, and deletes, the addresses on the server', (
      tester,
    ) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        api.routes({
          'GET api/addresses': FakeReply.json(200, {
            'status': 'success',
            'data': [
              {
                'id': _uuid,
                'name': 'Office',
                'streetAddress': 'Rainbow St',
                'city': 'Amman',
                'state': 'Amman',
                'postalCode': '11183',
                'country': 'Jordan',
                'isDefaultShipping': true,
              },
            ],
          }),
          'DELETE api/addresses/$_uuid': FakeReply.json(200, {
            'status': 'success',
            'message': 'Address deleted successfully',
          }),
        });
        await pumpPage(tester, const AddressesPage(), screen: _tall);
        await settle(tester);

        expect(find.text('Office'), findsOneWidget);

        await tester.tap(
          find.byWidgetPredicate((w) => w is PopupMenuButton).first,
        );
        await settle(tester, frames: 4);
        await tester.tap(find.text('حذف').last);
        await settle(tester, frames: 4);
        await tester.tap(find.widgetWithText(FilledButton, 'حذف'));
        await settle(tester);

        expect(
          api.requests.where(
            (r) => r.method == 'DELETE' && r.path == 'api/addresses/$_uuid',
          ),
          hasLength(1),
        );
        expect(find.text('Office'), findsNothing);
        await unmount(tester);
      });
    });

    testWidgets('offline: shows the cached addresses and why', (tester) async {
      await ignoringFontErrors(() async {
        final api = await setUpTestApp();
        await SavedAddressesLocalDataSource.saveAll([
          const SavedAddressModel(
            id: _uuid,
            label: 'Home',
            streetAddress: 'Rainbow St',
            city: 'Amman',
            state: 'Amman',
            postalCode: '11183',
            country: 'Jordan',
            phone: '',
            latitude: 0,
            longitude: 0,
            isDefault: true,
          ),
        ]);
        api.handler = (_) => FakeReply.failure(DioExceptionType.receiveTimeout);
        await pumpPage(tester, const AddressesPage(), screen: _tall);
        await settle(tester);

        expect(find.text('Home'), findsOneWidget);
        expect(
          find.text('الخادم تأخر في الرد. حاول مرة أخرى.'),
          findsOneWidget,
        );
        await unmount(tester);
      });
    });
  });
}
