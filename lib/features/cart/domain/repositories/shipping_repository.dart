import '../entities/shipping_rate_entity.dart';

abstract class ShippingRepository {
  Future<ShippingRateEntity> calculateShipping({
    required String city,
    String? streetAddress,
  });

  /// Zone names of the governorates a customer can choose (never empty).
  Future<List<String>> governorateNames();
}
