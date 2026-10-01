import 'dart:async';

import 'package:dio/dio.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_repository.dart';
import '../auth/auth_session.dart';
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

enum _SessionRefreshResult { success, invalid, transient, missing }

class _AuthInterceptor extends Interceptor {
  _AuthInterceptor(this._dio);

  final Dio _dio;
  final AuthRepository _authRepository = AuthRepository();

  static const _nativeRetriedKey = 'auth_native_retried';
  static const _refreshRetriedKey = 'auth_refresh_retried';

  bool _refreshing = false;
  Completer<_SessionRefreshResult>? _refreshCompleter;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await TokenStorage.instance.accessToken;
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    if (err.response?.statusCode != 401) {
      return handler.next(err);
    }

    final opts = err.requestOptions;

    if (opts.extra[_nativeRetriedKey] != true) {
      final adopted = await WalletCaptureBridge.reconcileNativeSessionTokens();
      if (adopted) {
        return _retryRequest(opts, handler, {_nativeRetriedKey: true});
      }
    }

    if (opts.extra[_refreshRetriedKey] != true) {
      await WalletCaptureBridge.reconcileNativeSessionTokens();
      final result = await _refreshSession();
      switch (result) {
        case _SessionRefreshResult.success:
          return _retryRequest(opts, handler, {
            _nativeRetriedKey: true,
            _refreshRetriedKey: true,
          });
        case _SessionRefreshResult.invalid:
          final adopted =
              await WalletCaptureBridge.reconcileNativeSessionTokens();
          if (adopted) {
            return _retryRequest(opts, handler, {
              _nativeRetriedKey: true,
              _refreshRetriedKey: true,
            });
          }
          await AuthController.instance.signOut();
          return handler.next(err);
        case _SessionRefreshResult.transient:
          return handler.next(err);
        case _SessionRefreshResult.missing:
          await AuthController.instance.signOut();
          return handler.next(err);
      }
    }

    await AuthController.instance.signOut();
    return handler.next(err);
  }

  Future<_SessionRefreshResult> _refreshSession() async {
    final inFlight = _refreshCompleter;
    if (_refreshing && inFlight != null) {
      return inFlight.future;
    }

    _refreshing = true;
    _refreshCompleter = Completer<_SessionRefreshResult>();
    try {
      final refresh = await TokenStorage.instance.refreshToken;
      if (refresh == null || refresh.isEmpty) {
        _refreshCompleter!.complete(_SessionRefreshResult.missing);
        return _SessionRefreshResult.missing;
      }

      final tokens = await _authRepository.refresh(refresh);
      await _authRepository.persistTokens(tokens);
      await syncWalletCaptureCredentials(
        isAuthenticated: AuthController.instance.isAuthenticated,
        isSelfHost: AuthController.instance.isSelfHost,
        serverUrl: AuthController.instance.serverUrl,
        authToken: tokens.accessToken,
        refreshToken: tokens.refreshToken,
      );
      _refreshCompleter!.complete(_SessionRefreshResult.success);
      return _SessionRefreshResult.success;
    } on DioException catch (error) {
      final result = AuthSession.isInvalidRefresh(error)
          ? _SessionRefreshResult.invalid
          : _SessionRefreshResult.transient;
      _refreshCompleter!.complete(result);
      return result;
    } catch (_) {
      _refreshCompleter!.complete(_SessionRefreshResult.transient);
      return _SessionRefreshResult.transient;
    } finally {
      _refreshing = false;
      _refreshCompleter = null;
    }
  }

  Future<void> _retryRequest(
    RequestOptions opts,
    ErrorInterceptorHandler handler,
    Map<String, bool> extraFlags,
  ) async {
    try {
      final token = await TokenStorage.instance.accessToken;
      final extra = Map<String, dynamic>.from(opts.extra)..addAll(extraFlags);
      final retryOpts = opts.copyWith(
        extra: extra,
        headers: Map<String, dynamic>.from(opts.headers),
      );
      if (token != null && token.isNotEmpty) {
        retryOpts.headers['Authorization'] = 'Bearer $token';
      }
      final response = await _dio.fetch(retryOpts);
      handler.resolve(response);
    } on DioException catch (retryErr) {
      handler.next(retryErr);
    }
  }
}
