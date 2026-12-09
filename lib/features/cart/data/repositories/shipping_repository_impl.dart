import '../../../../core/utils/jordan_governorates.dart';
import '../../domain/entities/shipping_rate_entity.dart';
import '../../domain/repositories/shipping_repository.dart';
import '../datasources/shipping_remote_datasource.dart';

class ShippingRepositoryImpl implements ShippingRepository {
  final ShippingRemoteDataSource _remoteDataSource;

  ShippingRepositoryImpl({
    required ShippingRemoteDataSource remoteDataSource,
  }) : _remoteDataSource = remoteDataSource;

  @override
  Future<ShippingRateEntity> calculateShipping({
    required String city,
    String? streetAddress,
  }) {
    return _remoteDataSource.calculateShipping(
      city: city,
      streetAddress: streetAddress,
    );
  }

  List<String>? _governorateNames;

  /// Read once per app run: the zones change rarely.
  @override
  Future<List<String>> governorateNames() async {
    final cached = _governorateNames;
    if (cached != null) return cached;
    final names = await _remoteDataSource.fetchGovernorateNames();
    // Keep a server list only; retry next time after a fallback.
    if (names.join() != JordanGovernorates.fallbackNames.join()) {
      _governorateNames = names;
    }
    return names;
  }
}
