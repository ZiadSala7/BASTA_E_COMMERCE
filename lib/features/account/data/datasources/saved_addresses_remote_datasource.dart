import 'dart:developer';

import 'package:dio/dio.dart';

import '../../../../core/api/api_error.dart';
import '../../../../core/api/dio_consumer.dart';
import '../../../../core/api/endpoints.dart';

/// The customer's saved delivery addresses on the server (`/api/addresses`).
/// Rows are `{id, name, streetAddress, city, state, postalCode, country,
/// isDefaultShipping, createdAt}`.
class SavedAddressesRemoteDataSource {
  const SavedAddressesRemoteDataSource({required DioConsumer dioConsumer})
    : _dio = dioConsumer;

  final DioConsumer _dio;

  Future<List<Map<String, dynamic>>> fetchAll() async {
    try {
      final response = await _dio.get(Endpoints.addresses);
      final data = _asMap(response.data)['data'];
      return (data is List ? data : const [])
          .whereType<Map>()
          .map(Map<String, dynamic>.from)
          .toList();
    } on DioException catch (error, stackTrace) {
      log('Get addresses failed', error: error, stackTrace: stackTrace);
      throw Exception(apiErrorMessage(error));
    }
  }

  Future<Map<String, dynamic>> create(Map<String, dynamic> body) async {
    try {
      final response = await _dio.post(Endpoints.addresses, data: body);
      return _asMap(_asMap(response.data)['data']);
    } on DioException catch (error, stackTrace) {
      log('Create address failed', error: error, stackTrace: stackTrace);
      throw Exception(apiErrorMessage(error));
    }
  }

  Future<Map<String, dynamic>> update(
    String id,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await _dio.patch(Endpoints.address(id), data: body);
      return _asMap(_asMap(response.data)['data']);
    } on DioException catch (error, stackTrace) {
      log('Update address failed', error: error, stackTrace: stackTrace);
      throw Exception(apiErrorMessage(error));
    }
  }

  /// An address that is already gone (404) counts as deleted.
  Future<void> delete(String id) async {
    try {
      await _dio.delete(Endpoints.address(id));
    } on DioException catch (error, stackTrace) {
      if (error.response?.statusCode == 404) return;
      log('Delete address failed', error: error, stackTrace: stackTrace);
      throw Exception(apiErrorMessage(error));
    }
  }

  Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }
}
