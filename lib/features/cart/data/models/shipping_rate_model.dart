import '../../domain/entities/shipping_rate_entity.dart';

class ShippingRateModel extends ShippingRateEntity {
  const ShippingRateModel({
    required super.city,
    required super.shippingFee,
    super.estimatedDeliveryDays,
  });

  factory ShippingRateModel.fromJson(Map<String, dynamic> json) {
    final payload = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : json;

    final options = payload['options'];
    final option = options is List ? _cheapestOption(options) : null;
    final rawFee =
        option?['totalCost'] ??
        payload['shippingFee'] ??
        payload['shipping_fee'] ??
        payload['fee'] ??
        payload['rate'];

    final fee = rawFee is num
        ? rawFee.toDouble()
        : double.tryParse(rawFee?.toString().trim() ?? '');

    if (fee == null || !fee.isFinite || fee < 0) {
      throw const FormatException(
        'Shipping response does not contain a valid shipping fee.',
      );
    }

    return ShippingRateModel(
      city: (payload['city'] ?? payload['zoneMatched'] ?? '').toString(),
      shippingFee: fee,
      estimatedDeliveryDays:
          (option?['estimatedDays'] ??
                  payload['estimatedDeliveryDays'] ??
                  payload['estimated_delivery_days'] ??
                  payload['deliveryDays'])
              ?.toString(),
    );
  }

  static Map<String, dynamic>? _cheapestOption(List<dynamic> options) {
    Map<String, dynamic>? cheapest;
    double? lowestCost;

    for (final item in options) {
      if (item is! Map) continue;
      final option = Map<String, dynamic>.from(item);
      final rawCost = option['totalCost'];
      final cost = rawCost is num
          ? rawCost.toDouble()
          : double.tryParse(rawCost?.toString().trim() ?? '');
      if (cost == null || !cost.isFinite || cost < 0) continue;
      if (lowestCost == null || cost < lowestCost) {
        cheapest = option;
        lowestCost = cost;
      }
    }

    return cheapest;
  }
}
