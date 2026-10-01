import 'package:dio/dio.dart';

import '../api/api_config.dart';
import '../api/api_errors.dart';
import 'auth_config.dart';
import 'token_storage.dart';

class AuthTokenResponse {
  AuthTokenResponse({
    required this.accessToken,
    required this.refreshToken,
    this.userId,
    this.tenantId,
    this.email,
    this.displayName,
    this.role,
  });

  factory AuthTokenResponse.fromJson(Map<String, dynamic> json) {
    return AuthTokenResponse(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String,
      userId: json['userId'] as String?,
      tenantId: json['tenantId'] as String?,
      email: json['email'] as String?,
      displayName: json['displayName'] as String?,
      role: json['role'] as String?,
    );
  }

  final String accessToken;
  final String refreshToken;
  final String? userId;
  final String? tenantId;
  final String? email;
  final String? displayName;
  final String? role;
}

/// HTTP client for `/api/v1/auth/*` endpoints.
///
/// Login, register, and password-reset calls are rate-limited on the server
/// (20 requests per 15 minutes per client IP). The app surfaces HTTP 429 via
/// [apiLoadErrorMessage] — there is no separate client-side throttle.
class AuthRepository {
  AuthRepository() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.defaultBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        headers: const {'Accept': 'application/json'},
      ),
    );
  }

  late final Dio _dio;

  void refreshBaseUrl() {
    _dio.options.baseUrl = ApiConfig.baseUrl;
  }

  Future<AuthConfig> fetchConfig() async {
    refreshBaseUrl();
    try {
      final response = await _dio.get<Map<String, dynamic>>('/api/v1/auth/config');
      return AuthConfig.fromJson(response.data ?? {});
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        return AuthConfig.legacy();
      }
      rethrow;
    }
  }

  Future<AuthTokenResponse> register({
    required String email,
    required String password,
    String? displayName,
    String? setupToken,
  }) async {
    refreshBaseUrl();
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/auth/register',
      data: {
        'email': email,
        'password': password,
        if (displayName != null) 'displayName': displayName,
        if (setupToken != null) 'setupToken': setupToken,
      },
    );
    return AuthTokenResponse.fromJson(response.data!);
  }

  Future<AuthTokenResponse> login({
    required String email,
    required String password,
  }) async {
    refreshBaseUrl();
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/auth/login',
      data: {'email': email, 'password': password},
    );
    return AuthTokenResponse.fromJson(response.data!);
  }

  Future<AuthTokenResponse> refresh(String refreshToken) async {
    refreshBaseUrl();
    final response = await _dio.post<Map<String, dynamic>>(
      '/api/v1/auth/refresh',
      data: {'refreshToken': refreshToken},
    );
    return AuthTokenResponse.fromJson(response.data!);
  }

  Future<void> logout(String? refreshToken) async {
    refreshBaseUrl();
    await _dio.post<void>(
      '/api/v1/auth/logout',
      data: refreshToken == null ? null : {'refreshToken': refreshToken},
    );
  }

  /// Always succeeds from the caller's perspective (no email enumeration).
  Future<String> requestPasswordReset(String email) async {
    refreshBaseUrl();
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/auth/password/forgot',
        data: {'email': email.trim()},
      );
      return response.data?['message'] as String? ??
          'If this email can be used, check your inbox for next steps';
    } on DioException catch (error) {
      if (error.response?.statusCode == 429) {
        throw AuthException(apiLoadErrorMessage(error));
      }
      rethrow;
    }
  }

  Future<void> resetPassword({
    required String token,
    required String password,
  }) async {
    refreshBaseUrl();
    try {
      await _dio.post<void>(
        '/api/v1/auth/password/reset',
        data: {'token': token.trim(), 'password': password},
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 429) {
        throw AuthException(apiLoadErrorMessage(error));
      }
      rethrow;
    }
  }

  Future<void> persistTokens(AuthTokenResponse tokens) {
    return TokenStorage.instance.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
  }
}

/// Auth flow failure with a user-safe message.
class AuthException implements Exception {
  AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
