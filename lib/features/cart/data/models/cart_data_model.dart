import '../../domain/entities/cart_data_entity.dart';
import 'cart_item_model.dart';

class CartDataModel extends CartDataEntity {
  const CartDataModel({
    super.cartId,
    required super.cartTotal,
    required List<CartItemModel> super.items,
    super.appliedCouponCode,
    super.couponDiscount,
  });

  factory CartDataModel.fromJson(Map<String, dynamic> json) {
    final rawData = json['data'];
    final payload = rawData is Map<String, dynamic>
        ? rawData
        : (rawData is Map ? Map<String, dynamic>.from(rawData) : json);

    final rawItems =
        payload['items'] ?? payload['cartItems'] ?? payload['products'];
    final itemsList = (rawItems is List ? rawItems : const <dynamic>[])
        .whereType<Map>()
        .map((item) => CartItemModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    final rawTotal =
        payload['cartTotal'] ??
        payload['cart_total'] ??
        payload['total'] ??
        payload['subtotal'];
    final cartTotal = (rawTotal is num)
        ? rawTotal.toDouble()
        : (double.tryParse((rawTotal ?? '').toString().trim()) ??
              itemsList.fold<double>(
                0.0,
                (sum, item) => sum + (item.activePrice * item.quantity),
              ));

    final couponCode = _couponCode(payload);

    return CartDataModel(
      cartId:
          payload['cartId']?.toString() ??
          payload['cart_id']?.toString() ??
          payload['id']?.toString(),
      cartTotal: cartTotal,
      items: itemsList,
      appliedCouponCode: couponCode,
      couponDiscount: couponCode == null ? 0 : _couponDiscount(payload),
    );
  }

  /// `GET /api/carts` documents no coupon field, so accept the shapes the
  /// apply-coupon response uses (`appliedCoupon`) plus common alternatives:
  /// a plain code string or an object carrying `code`.
  static String? _couponCode(Map<String, dynamic> payload) {
    for (final key in const [
      'appliedCoupon',
      'applied_coupon',
      'couponCode',
      'coupon_code',
      'coupon',
    ]) {
      final value = payload[key];
      final code = value is Map ? value['code'] : value;
      if (code is String && code.trim().isNotEmpty) return code.trim();
    }
    return null;
  }

  static double _couponDiscount(Map<String, dynamic> payload) {
    final coupon = payload['appliedCoupon'] ?? payload['coupon'];
    final raw =
        payload['discountAmount'] ??
        payload['discount_amount'] ??
        payload['couponDiscount'] ??
        (coupon is Map ? coupon['discountAmount'] : null);
    final value = raw is num
        ? raw.toDouble()
        : double.tryParse((raw ?? '').toString().trim());
    return value == null || value.isNaN || value < 0 ? 0 : value;
  }

  Map<String, dynamic> toJson() {
    return {
      'cartId': cartId,
      'cartTotal': cartTotal,
      if (appliedCouponCode != null) 'appliedCoupon': appliedCouponCode,
      if (appliedCouponCode != null) 'discountAmount': couponDiscount,
      'items': items
          .map((item) => (item is CartItemModel) ? item.toJson() : null)
          .whereType<Map<String, dynamic>>()
          .toList(),
    };
  }
}
