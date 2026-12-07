import '../entities/checkout_result_entity.dart';
import '../entities/order_entity.dart';

abstract class OrdersRepository {
  Future<List<OrderEntity>> getMyOrders();

  Future<OrderEntity?> getOrderById(String orderId);

  Future<String?> getOrderInvoiceUrl(String orderId);

  Future<List<int>?> downloadOrderInvoice(String orderId);

  /// Cancels the customer's own order before it ships (`POST
  /// /orders/:id/cancel`). Card payments are cancelled with [cancelPayment].
  Future<OrderEntity> cancelOrder(String orderId);

  Future<CheckoutResultEntity> checkout({
    required Map<String, dynamic> address,
    required String paymentMethod,
    String? couponCode,
  });

  Future<OrderEntity> verifyPayment(String orderId);

  Future<void> cancelPayment(String orderId);
}
