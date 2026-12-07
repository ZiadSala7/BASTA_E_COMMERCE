import 'cart_item_entity.dart';

class CartDataEntity {
  final String? cartId;
  final double cartTotal;
  final List<CartItemEntity> items;

  /// Coupon the server reports as applied to this cart, if any.
  final String? appliedCouponCode;

  /// Discount the server reports for [appliedCouponCode] (0 when unknown).
  final double couponDiscount;

  /// Why the coupon saved on the cart no longer applies (e.g. it expired or
  /// the items changed); the server then reports no [appliedCouponCode].
  final String? couponError;

  const CartDataEntity({
    this.cartId,
    required this.cartTotal,
    required this.items,
    this.appliedCouponCode,
    this.couponDiscount = 0,
    this.couponError,
  });

  int get totalItemCount =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);
}
