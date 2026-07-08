import 'package:dio/dio.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_repository.dart';
import '../auth/token_storage.dart';
import '../wallet_capture/wallet_capture_bridge.dart';
import 'api_config.dart';

/// Shared HTTP client for Sprout Finance REST endpoints.
class SproutApiClient {
  SproutApiClient._() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.defaultBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        headers: const {'Accept': 'application/json'},
      ),
    );
    _dio.interceptors.add(_AuthInterceptor(_dio));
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
    Options? options,
  }) {
    refreshBaseUrl();
    return _dio.post<T>(
      path,
      data: data,
      queryParameters: queryParameters,
      options: (options ?? Options()).copyWith(
        contentType: Headers.jsonContentType,
      ),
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

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._dio);

  final Dio _dio;
  final AuthRepository _authRepository = AuthRepository();
  bool _refreshing = false;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final token = await TokenStorage.instance.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode != 401 || _refreshing) {
      return handler.next(err);
    }

    await WalletCaptureBridge.reconcileNativeSessionTokens();
    final reconciledAccess = await TokenStorage.instance.accessToken;
    if (reconciledAccess != null && reconciledAccess.isNotEmpty) {
      try {
        final opts = err.requestOptions;
        opts.headers['Authorization'] = 'Bearer $reconciledAccess';
        final response = await _dio.fetch(opts);
        return handler.resolve(response);
      } on DioException catch (retryErr) {
        if (retryErr.response?.statusCode != 401) {
          return handler.next(retryErr);
        }
      } catch (_) {
        // Fall through to Dart refresh when native reconciliation did not recover auth.
      }
    }

    final refresh = await TokenStorage.instance.refreshToken;
    if (refresh == null || refresh.isEmpty) {
      await AuthController.instance.signOut();
      return handler.next(err);
    }
    try {
      _refreshing = true;
      final tokens = await _authRepository.refresh(refresh);
      await _authRepository.persistTokens(tokens);
      await syncWalletCaptureCredentials(
        isAuthenticated: AuthController.instance.isAuthenticated,
        isSelfHost: AuthController.instance.isSelfHost,
        serverUrl: AuthController.instance.serverUrl,
        authToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      final opts = err.requestOptions;
      opts.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
      final response = await _dio.fetch(opts);
      return handler.resolve(response);
    } catch (_) {
      await AuthController.instance.signOut();
      return handler.next(err);
    } finally {
      _refreshing = false;
    }
  }
}
