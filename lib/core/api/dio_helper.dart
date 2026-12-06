import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'api_interceptors.dart';
import 'api_keys.dart';

class DioHelper {
  static Dio? _dio;

  static Dio get dio {
    _dio ??= Dio(
      BaseOptions(
        baseUrl: ApiKeys.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
        headers: {
          'Content-Type': 'application/json',
          // Add other default headers if needed
        },
      ),
    );
    return _dio!;
  }

  static void init() {
    dio.options.baseUrl = ApiKeys.baseUrl;

    // Add interceptors
    dio.interceptors.add(ApiInterceptors());
    // Full request/response logging exposes bearer tokens, passwords, phone
    // numbers and addresses, so it is limited to debug builds.
    if (kDebugMode) {
      dio.interceptors.add(
        LogInterceptor(
          request: true,
          requestHeader: true,
          requestBody: true,
          responseHeader: true,
          responseBody: true,
          error: true,
        ),
      );
    }
  }
}
