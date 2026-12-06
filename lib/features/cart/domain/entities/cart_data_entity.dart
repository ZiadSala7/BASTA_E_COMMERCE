import 'cart_item_entity.dart';

class CartDataEntity {
  final String? cartId;
  final double cartTotal;
  final List<CartItemEntity> items;

  /// Coupon the server reports as applied to this cart, if any.
  final String? appliedCouponCode;

  /// Discount the server reports for [appliedCouponCode] (0 when unknown).
  final double couponDiscount;

  const CartDataEntity({
    this.cartId,
    required this.cartTotal,
    required this.items,
    this.appliedCouponCode,
    this.couponDiscount = 0,
  });

  int get totalItemCount =>
      items.fold<int>(0, (sum, item) => sum + item.quantity);
}
