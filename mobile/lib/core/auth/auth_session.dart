import 'dart:convert';

import 'package:dio/dio.dart';

/// Session recovery helpers — stay signed in across network blips; only drop
/// the session when the refresh token is actually rejected.
abstract final class AuthSession {
  static const accessTokenRefreshSkew = Duration(seconds: 60);

  /// True when `/auth/refresh` (or equivalent) failed because the token is dead.
  static bool isInvalidRefresh(DioException error) {
    final status = error.response?.statusCode;
    return status == 401 || status == 403;
  }

  /// True when the access token is missing or past `exp` (with a small skew).
  ///
  /// Unreadable JWTs return false so we do not rotate on every launch — a later
  /// 401 still refreshes through the API interceptor.
  static bool accessTokenNeedsRefresh(
    String? token, {
    Duration skew = accessTokenRefreshSkew,
    DateTime? now,
  }) {
    if (token == null || token.trim().isEmpty) {
      return true;
    }
    final expiresAt = readExpiry(token);
    if (expiresAt == null) {
      return false;
    }
    final clock = now ?? DateTime.now();
    return !clock.toUtc().isBefore(expiresAt.subtract(skew));
  }

  static DateTime? readExpiry(String jwt) {
    final parts = jwt.split('.');
    if (parts.length < 2) {
      return null;
    }
    try {
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
      );
      if (payload is! Map<String, dynamic>) {
        return null;
      }
      final exp = payload['exp'];
      final seconds = switch (exp) {
        int value => value,
        num value => value.toInt(),
        _ => null,
      };
      if (seconds == null) {
        return null;
      }
      return DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);
    } catch (_) {
      return null;
    }
  }
}
