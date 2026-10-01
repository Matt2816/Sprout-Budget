import 'package:dio/dio.dart';

/// True when the request failed before a response (offline / unreachable server).
bool isApiConnectionError(DioException error) {
  return error.type == DioExceptionType.connectionError ||
      error.type == DioExceptionType.connectionTimeout ||
      error.type == DioExceptionType.receiveTimeout ||
      error.type == DioExceptionType.sendTimeout;
}

/// User-facing message for failed API loads.
String apiLoadErrorMessage(DioException error) {
  if (error.response?.statusCode == 429) {
    return 'Too many attempts. Wait a few minutes and try again.';
  }
  if (isApiConnectionError(error)) {
    return 'Could not reach Sprout. Check your connection and pull to refresh.';
  }
  return 'Could not load data. Pull to refresh.';
}
