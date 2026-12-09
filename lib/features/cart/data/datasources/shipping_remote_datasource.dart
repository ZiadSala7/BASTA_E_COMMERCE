import 'dart:developer';

import 'package:dio/dio.dart';

import '../../../../core/api/api_error.dart';
import '../../../../core/api/dio_consumer.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/utils/jordan_governorates.dart';
import '../models/shipping_rate_model.dart';

abstract class ShippingRemoteDataSource {
  Future<ShippingRateModel> calculateShipping({
    required String city,
    String? streetAddress,
  });

  /// Governorates customers can choose (U4): active shipping zones from
  /// `GET /shipping/zones`, or the built-in 12 when they cannot be read.
  Future<List<String>> fetchGovernorateNames();
}

class ShippingRemoteDataSourceImpl implements ShippingRemoteDataSource {
  final DioConsumer _dioConsumer;

  const ShippingRemoteDataSourceImpl({required DioConsumer dioConsumer})
    : _dioConsumer = dioConsumer;

  @override
  Future<ShippingRateModel> calculateShipping({
    required String city,
    String? streetAddress,
  }) async {
    try {
      final response = await _dioConsumer.post(
        Endpoints.calculateShipping,
        data: {
          // Shipping is per governorate (U4): send the zone name, e.g.
          // "عمان" -> "Amman Governorate". Old servers match it exactly, new
          // ones also accept short and Arabic names. No `region`: it is
          // ignored by new servers and changed the fee on old ones.
          'city': JordanGovernorates.zoneNameFor(city),
          if (streetAddress != null && streetAddress.isNotEmpty)
            'streetAddress': streetAddress,
        },
      );

      final Map<String, dynamic> body = response.data is Map<String, dynamic>
          ? response.data as Map<String, dynamic>
          : (response.data is Map
                ? Map<String, dynamic>.from(response.data as Map)
                : <String, dynamic>{});

      return ShippingRateModel.fromJson(body);
    } on DioException catch (error, stackTrace) {
      log('Calculate shipping failed', error: error, stackTrace: stackTrace);
      throw Exception(_messageFromDio(error));
    } on FormatException catch (error, stackTrace) {
      log('Unreadable shipping response', error: error, stackTrace: stackTrace);
      throw Exception(unexpectedErrorMessage());
    }
  }

  String _messageFromDio(DioException error) => apiErrorMessage(error);

  @override
  Future<List<String>> fetchGovernorateNames() async {
    try {
      final response = await _dioConsumer.get(Endpoints.shippingZones);
      final body = response.data;
      final rows = body is Map ? body['data'] : body;
      if (rows is List) {
        final names = JordanGovernorates.namesFromZones([
          for (final row in rows)
            if (row is Map) Map<String, dynamic>.from(row),
        ]);
        if (names.isNotEmpty) return names;
      }
    } on DioException catch (error, stackTrace) {
      log('Shipping zones failed', error: error, stackTrace: stackTrace);
    } catch (error, stackTrace) {
      log('Unreadable shipping zones', error: error, stackTrace: stackTrace);
    }
    return JordanGovernorates.fallbackNames;
  }
}
