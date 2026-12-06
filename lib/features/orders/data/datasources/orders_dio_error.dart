import 'package:dio/dio.dart';

import '../../../../core/api/api_error.dart';

import '../../domain/exceptions/checkout_exception.dart';
import 'orders_response_parser.dart';

String ordersDioMessage(DioException error) => apiErrorMessage(error);

CheckoutException checkoutExceptionFromDio(DioException error) {
  final body = responseMap(error.response?.data);
  return CheckoutException(
    message: ordersDioMessage(error),
    errorName: _firstText(body, const ['name', 'errorName', 'error', 'type']),
    productId: _firstText(body, const ['productId', 'product_id']),
    statusCode: error.response?.statusCode,
  );
}

String? _firstText(Map<String, dynamic> body, List<String> keys) {
  final data = responseMap(body['data']);
  final details = responseMap(body['details']);
  for (final source in [body, data, details]) {
    for (final key in keys) {
      final value = source[key];
      if (value == null || value is Map || value is List) continue;
      final text = value.toString().trim();
      if (text.isNotEmpty) return text;
    }
  }
  return null;
}
