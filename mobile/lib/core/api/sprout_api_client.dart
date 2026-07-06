import 'package:dio/dio.dart';

import 'api_config.dart';

/// Shared HTTP client for Sprout Finance REST endpoints.
class SproutApiClient {
  SproutApiClient._() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        headers: const {'Accept': 'application/json'},
      ),
    );
  }

  static final SproutApiClient instance = SproutApiClient._();

  late final Dio _dio;

  Dio get dio => _dio;

  void refreshBaseUrl() {
    _dio.options.baseUrl = ApiConfig.baseUrl;
  }

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) {
    refreshBaseUrl();
    return _dio.get<T>(path, queryParameters: queryParameters);
  }

  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
  }) {
    refreshBaseUrl();
    return _dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: Options(contentType: Headers.jsonContentType),
    );
  }

  Future<Response<T>> put<T>(String path, {Object? data}) {
    refreshBaseUrl();
    return _dio.put<T>(
      path,
      data: data,
      options: Options(contentType: Headers.jsonContentType),
    );
  }

  Future<Response<T>> patch<T>(String path, {Object? data}) {
    refreshBaseUrl();
    return _dio.patch<T>(
      path,
      data: data,
      options: Options(contentType: Headers.jsonContentType),
    );
  }

  Future<Response<T>> delete<T>(String path) {
    refreshBaseUrl();
    return _dio.delete<T>(path);
  }
}
