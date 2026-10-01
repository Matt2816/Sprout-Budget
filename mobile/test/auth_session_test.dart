import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/core/auth/auth_session.dart';

void main() {
  group('AuthSession.isInvalidRefresh', () {
    test('treats 401 and 403 as a dead refresh token', () {
      expect(AuthSession.isInvalidRefresh(_dio(401)), isTrue);
      expect(AuthSession.isInvalidRefresh(_dio(403)), isTrue);
    });

    test('treats timeouts and 5xx as transient', () {
      expect(
        AuthSession.isInvalidRefresh(
          DioException(
            requestOptions: RequestOptions(path: '/api/v1/auth/refresh'),
            type: DioExceptionType.connectionError,
          ),
        ),
        isFalse,
      );
      expect(AuthSession.isInvalidRefresh(_dio(500)), isFalse);
      expect(AuthSession.isInvalidRefresh(_dio(503)), isFalse);
    });
  });

  group('AuthSession.accessTokenNeedsRefresh', () {
    final now = DateTime.utc(2026, 8, 29, 18, 30);

    test('refreshes when the token is missing', () {
      expect(AuthSession.accessTokenNeedsRefresh(null, now: now), isTrue);
      expect(AuthSession.accessTokenNeedsRefresh('  ', now: now), isTrue);
    });

    test('does not refresh a token that is still valid', () {
      final token = _jwt(exp: now.add(const Duration(minutes: 10)));
      expect(AuthSession.accessTokenNeedsRefresh(token, now: now), isFalse);
    });

    test('refreshes when the token is expired or inside the skew window', () {
      final expired = _jwt(exp: now.subtract(const Duration(seconds: 1)));
      expect(AuthSession.accessTokenNeedsRefresh(expired, now: now), isTrue);

      final nearExpiry = _jwt(exp: now.add(const Duration(seconds: 30)));
      expect(AuthSession.accessTokenNeedsRefresh(nearExpiry, now: now), isTrue);
    });

    test('does not force-rotate an unreadable token', () {
      expect(AuthSession.accessTokenNeedsRefresh('not-a-jwt', now: now), isFalse);
    });
  });
}

DioException _dio(int status) {
  final options = RequestOptions(path: '/api/v1/auth/refresh');
  return DioException(
    requestOptions: options,
    response: Response<void>(requestOptions: options, statusCode: status),
    type: DioExceptionType.badResponse,
  );
}

String _jwt({required DateTime exp}) {
  final header = base64Url.encode(utf8.encode('{"alg":"none"}'));
  final payload = base64Url.encode(
    utf8.encode(
      jsonEncode({'exp': exp.toUtc().millisecondsSinceEpoch ~/ 1000}),
    ),
  );
  return '$header.$payload.sig';
}
