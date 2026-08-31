import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/core/api/category_repository.dart';
import 'package:sprout_mobile/core/api/insights_repository.dart';
import 'package:sprout_mobile/core/api/sprout_api_client.dart';
import 'package:sprout_mobile/features/insights/insights_state.dart';

void main() {
  group('InsightsRepository offline detection', () {
    test('connection errors are treated as offline', () {
      expect(
        InsightsRepository.isOfflineErrorForTest(
          DioException(
            requestOptions: RequestOptions(path: '/api/v1/insights'),
            type: DioExceptionType.connectionError,
          ),
        ),
        isTrue,
      );
    });

    test('401 responses are not treated as offline', () {
      expect(
        InsightsRepository.isOfflineErrorForTest(
          DioException(
            requestOptions: RequestOptions(path: '/api/v1/insights'),
            type: DioExceptionType.badResponse,
            response: Response(
              requestOptions: RequestOptions(path: '/api/v1/insights'),
              statusCode: 401,
            ),
          ),
        ),
        isFalse,
      );
    });
  });

  test('parses category insight monthly totals returned as strings', () async {
    final repository = InsightsRepository(
      client: _FakeSproutApiClient(),
      categories: _FakeCategoryRepository(),
    );

    final detail = await repository.fetchCategoryInsight(
      '10000000-0000-0000-0000-00000000000a',
      const InsightsUiState(preset: InsightsPreset.thisMonth),
    );

    expect(detail.totalSpent, 3);
    expect(detail.sparklineValues, [3]);
    expect(detail.sparklineMonths, ['Aug']);
  });
}

class _FakeSproutApiClient implements SproutApiClient {
  final Dio _dio = Dio();

  @override
  Dio get dio => _dio;

  @override
  void refreshBaseUrl() {}

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: {
        'totalSpent': '3',
        'shareOfSpending': 1.0,
        'monthlyTotals': [
          {'month': '2026-08', 'amount': '3'},
        ],
        'transactions': {
          'items': <Map<String, dynamic>>[],
          'nextCursor': '',
        },
      } as T,
    );
  }

  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Response<T>> put<T>(String path, {Object? data}) {
    throw UnimplementedError();
  }

  @override
  Future<Response<T>> patch<T>(String path, {Object? data}) {
    throw UnimplementedError();
  }

  @override
  Future<Response<T>> delete<T>(String path) {
    throw UnimplementedError();
  }
}

class _FakeCategoryRepository extends CategoryRepository {
  @override
  Future<Map<String, String>> nameLookup() async => {};
}
