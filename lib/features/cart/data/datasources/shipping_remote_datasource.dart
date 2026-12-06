import 'dart:developer';

import 'package:dio/dio.dart';

import '../../../../core/api/api_error.dart';
import '../../../../core/api/dio_consumer.dart';
import '../../../../core/api/endpoints.dart';
import '../models/shipping_rate_model.dart';

abstract class ShippingRemoteDataSource {
  Future<ShippingRateModel> calculateShipping({
    required String city,
    String? streetAddress,
  });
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
          // Geocoding providers may return Arabic names, while the API's
          // shipping zones use canonical English names.
          'city': _normalizeShippingCity(city),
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

  String _normalizeShippingCity(String city) {
    final normalized = city.trim().toLowerCase().replaceAll('\u0640', '');
    switch (normalized) {
      case '\u0639\u0645\u0651\u0627\u0646':
      case '\u0639\u0645\u0627\u0646':
      case 'amman':
        return 'Amman';
      default:
        return city.trim();
    }
  }
}
