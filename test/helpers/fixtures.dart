// Response bodies captured from https://api.bs6a.com on 2026-12-06 (public
// endpoints), trimmed and with personal data removed. Authenticated shapes
// (cart, orders, favorites, notifications) follow md/ docs because they
// could not be captured without a login.
import 'package:busta/core/api/dio_helper.dart';

final String _soon = DateTime.now()
    .add(const Duration(days: 2))
    .toUtc()
    .toIso8601String();
final String _past = DateTime.now()
    .subtract(const Duration(hours: 3))
    .toUtc()
    .toIso8601String();

Map<String, dynamic> bannersBody() => {
  'status': 'success',
  'data': [
    {
      'id': 'e4f15472-dbfd-46b5-a871-de73a525da01',
      'imageUrl': '/uploads/banners/banner-1.jpg',
      'linkUrl': null,
      'isActive': true,
      'status': 'APPROVED',
      'createdAt': '2026-11-17T14:25:41.760Z',
    },
  ],
};

Map<String, dynamic> categoriesBody() => {
  'status': 'success',
  'data': [
    {
      'id': 'b53d3e89-be67-47cc-b7e3-50e0c48cdd53',
      'name': 'الإلكترونيات',
      'slug': 'electronics',
      'description': 'هواتف ذكية',
      'imageUrl': '/uploads/categories/category-1.jpg',
      'parentId': null,
    },
    {
      'id': 'c2',
      'name': 'ملابس رياضية',
      'slug': 'sportswear',
      'description': '',
      'imageUrl': null,
      'parentId': null,
    },
  ],
};

Map<String, dynamic> storesBody() => {
  'status': 'success',
  'totalItems': 2,
  'totalPages': 1,
  'currentPage': '1',
  'limit': '10',
  'data': [
    {
      'id': '4c5a4c06-46e3-45a8-80a1-9961d3497456',
      'vendorId': 'v1',
      'name': 'BLUE',
      'slug': 'BLUE',
      'description': 'ملابس ',
      'status': 'APPROVED',
      'logoUrl': null,
      'createdAt': '2026-12-06T09:50:12.541Z',
    },
    {
      'id': '01f1beb4-108a-4397-9f95-9e7378e8de5e',
      'vendorId': 'v1',
      'name': 'متجر مصر',
      'slug': 'eg-1',
      'description': 'متجر حديث',
      'status': 'APPROVED',
      'logoUrl': null,
      'createdAt': '2026-12-04T11:56:13.117Z',
    },
  ],
};

Map<String, dynamic> product({
  String id = '71e5ab79-8a42-45d0-9e9f-8e6497f3a041',
  String name = 'ساعه',
  String price = '25.00',
  String? compareAtPrice = '35.00',
  bool discountExpired = false,
  int stock = 5,
}) => {
  'id': id,
  'name': name,
  'slug': name,
  'description': 'ساعه الكترونية',
  'basePrice': price,
  'weightInKg': '1.00',
  'storeName': 'BLUE',
  'storeSlug': 'BLUE',
  'categoryName': 'الإلكترونيات',
  'categorySlug': 'electronics',
  'price': price,
  'compareAtPrice': compareAtPrice,
  'discountEndDate': compareAtPrice == null
      ? null
      : (discountExpired ? _past : _soon),
  'stockQuantity': stock,
  'defaultVariantId': 'var-$id',
  'variants': [
    {
      'id': 'var-$id',
      'productId': id,
      'attributes': {'اللون': 'اسود'},
      'price': price,
      'compareAtPrice': compareAtPrice,
      'discountEndDate': compareAtPrice == null
          ? null
          : (discountExpired ? _past : _soon),
      'stockQuantity': stock,
      'sku': 'SKU-1',
      'imageId': null,
    },
  ],
  'images': [
    {
      'id': 'img-$id',
      'productId': id,
      'imageUrl': '/uploads/products/product-1.png',
      'orderIndex': 0,
    },
  ],
};

Map<String, dynamic> productsBody() => {
  'status': 'success',
  'totalItems': 2,
  'totalPages': 1,
  'currentPage': '1',
  'limit': '10',
  'data': [
    product(),
    product(
      id: 'e6c01589-7254-44f5-9aea-e4cb6e9f44b1',
      name: 'حذاء رياضي',
      price: '30.00',
      compareAtPrice: null,
      stock: 12,
    ),
  ],
};

Map<String, dynamic> productDetailBody() => {
  'status': 'success',
  'data': product(),
};

Map<String, dynamic> reviewsBody() => {'status': 'success', 'data': []};

/// [coupon]/[discount] add a coupon the server reports as already applied.
Map<String, dynamic> cartBody({Object? coupon, num? discount}) => {
  'status': 'success',
  'data': {
    'cartId': 'cart-uuid',
    'cartTotal': 50.0,
    'appliedCoupon': ?coupon,
    'discountAmount': ?discount,
    'items': [
      {
        'cartItemId': 'item-1',
        'variantId': 'var-71e5ab79-8a42-45d0-9e9f-8e6497f3a041',
        'productId': '71e5ab79-8a42-45d0-9e9f-8e6497f3a041',
        'quantity': 2,
        'productName': 'ساعه',
        'storeName': 'BLUE',
        'storeSlug': 'BLUE',
        'price': '25.00',
        'activePrice': '25.00',
        'isSaleActive': false,
        'stockQuantity': 5,
        'images': [
          {'imageUrl': '/uploads/products/product-1.png'},
        ],
      },
    ],
  },
};

Map<String, dynamic> emptyListBody() => {'status': 'success', 'data': []};

Map<String, dynamic> ordersBody() => {
  'status': 'success',
  'data': [
    {
      'id': 'order-1',
      'orderNumber': 'ORD-2026-0042',
      'totalAmount': 53.48,
      'status': 'PROCESSING',
      'paymentStatus': 'PAID',
      'paymentMethod': 'CARD',
      'createdAt': '2026-12-01T10:00:00.000Z',
      'items': [
        {
          'id': 'oi-1',
          'productId': 'p1',
          'productName': 'ساعه',
          'quantity': 2,
          'price': '25.00',
        },
      ],
    },
  ],
};

Map<String, dynamic> notificationsBody() => {
  'status': 'success',
  'data': [
    {
      'id': 'n1',
      'type': 'ORDER',
      'title': 'تم شحن طلبك',
      'message': 'طلبك في الطريق',
      'link': '/orders/order-1',
      'isRead': false,
      'createdAt': '2026-12-05T10:00:00.000Z',
    },
  ],
};

Map<String, dynamic> userBody() => {
  'status': 'success',
  'user': {
    'id': 'u1',
    'name': 'Test Customer',
    'email': 'customer@example.com',
    'role': 'CUSTOMER',
    'phone': '+962790000000',
    'referralCode': 'A1B2C3D4',
  },
};

/// Base URL the app builds absolute image links from.
String get apiBase => DioHelper.dio.options.baseUrl;
