import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sprout_mobile/core/api/api_errors.dart';
import 'package:sprout_mobile/core/api/category_repository.dart';
import 'package:sprout_mobile/core/api/insights_repository.dart';
import 'package:sprout_mobile/core/api/sprout_api_client.dart';
import 'package:sprout_mobile/features/categories/models/category_item.dart';
import 'package:sprout_mobile/features/insights/insights_state.dart';

void main() {
  group('api connection errors', () {
    test('connection errors are detected', () {
      expect(
        isApiConnectionError(
          DioException(
            requestOptions: RequestOptions(path: '/api/v1/insights'),
            type: DioExceptionType.connectionError,
          ),
        ),
        isTrue,
      );
    });

    test('401 responses are not connection errors', () {
      expect(
        isApiConnectionError(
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

  test('maps monthly bar segments by categoryId', () async {
    final repository = InsightsRepository(
      client: _InsightsBarFakeClient(),
      categories: _FakeCategoryRepository(),
    );

    final snapshot = await repository.fetchInsights(
      const InsightsUiState(preset: InsightsPreset.thisMonth),
    );

    expect(snapshot.monthlyBars, isNotEmpty);
    final segments = snapshot.monthlyBars.first.segments;
    expect(segments.first.categoryId, 'cat-a');
    expect(segments.first.amount, 10);
  });

  test('maps compare payload from insights response', () async {
    final repository = InsightsRepository(
      client: _CompareFakeClient(),
      categories: _FakeCategoryRepository(),
    );

    final snapshot = await repository.fetchInsights(
      const InsightsUiState(preset: InsightsPreset.thisMonth),
    );

    expect(snapshot.compare.available, isTrue);
    expect(snapshot.compare.label, 'Compared to last month');
    expect(snapshot.compare.spendDelta, 214);
    expect(snapshot.compare.categoryDeltas, isNotEmpty);
    expect(snapshot.compare.categoryDeltas.first.label, 'Gifts');
    expect(snapshot.compare.categoryDeltas.first.delta, 40);
    expect(snapshot.topIncomeSources.first.label, 'Paycheck');
  });

  test('maps monthly trends from insights response', () async {
    final repository = InsightsRepository(
      client: _TrendsFakeClient(),
      categories: _FakeCategoryRepository(),
    );

    final snapshot = await repository.fetchInsights(
      const InsightsUiState(preset: InsightsPreset.trailing12Months),
    );

    expect(snapshot.hasMonthlyTrends, isTrue);
    expect(snapshot.monthlyTrends.spentValues, [100, 120]);
    expect(snapshot.monthlyTrends.savedValues, [20, 30]);
  });

  test('parses merchant insight response', () async {
    final repository = InsightsRepository(
      client: _MerchantFakeClient(),
      categories: _FakeCategoryRepository(),
    );

    final detail = await repository.fetchMerchantInsight(
      'Whole Foods',
      const InsightsUiState(preset: InsightsPreset.thisMonth),
    );

    expect(detail.merchantName, 'Whole Foods');
    expect(detail.totalSpent, 42);
    expect(detail.transactionCount, 3);
    expect(detail.trendValues, [42]);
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

class _InsightsBarFakeClient implements SproutApiClient {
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
    if (path.contains('/categories/')) {
      throw UnimplementedError();
    }
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      data: {
        'summary': {
          'transactionCount': 1,
          'income': '0',
          'expenses': '10',
          'surplus': '-10',
          'savingsRate': 0,
        },
        'spend': {
          'monthlyBars': [
            {
              'label': 'Aug',
              'segments': [
                {
                  'categoryId': 'cat-a',
                  'name': 'Coffee',
                  'amount': '10',
                  'color': 'gold',
                },
              ],
            },
          ],
          'categoryShares': <Map<String, dynamic>>[],
          'topCategories': <Map<String, dynamic>>[],
          'topMerchants': <Map<String, dynamic>>[],
        },
        'surplus': <String, dynamic>{},
        'trends': <String, dynamic>{},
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

class _CompareFakeClient implements SproutApiClient {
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
        'summary': {
          'transactionCount': 12,
          'income': '2300',
          'expenses': '1878',
          'surplus': '422',
          'savingsRate': 18,
        },
        'spend': {
          'monthlyBars': <Map<String, dynamic>>[],
          'categoryShares': <Map<String, dynamic>>[],
          'topCategories': <Map<String, dynamic>>[],
          'topMerchants': <Map<String, dynamic>>[],
        },
        'surplus': {
          'topIncomeSources': [
            {
              'rank': 1,
              'merchant': 'Paycheck',
              'amount': '2200',
              'share': 1,
            },
          ],
        },
        'trends': <String, dynamic>{},
        'compare': {
          'available': true,
          'label': 'Compared to last month',
          'current': {
            'from': '2026-12-01',
            'to': '2026-12-31',
            'label': 'Dec',
            'income': '2300',
            'expenses': '1878',
            'surplus': '422',
          },
          'prior': {
            'from': '2026-11-01',
            'to': '2026-11-30',
            'label': 'Nov',
            'income': '2200',
            'expenses': '1664',
            'surplus': '536',
          },
          'spendDelta': '214',
          'surplusDelta': '-114',
          'categoryDeltas': [
            {
              'rank': 1,
              'categoryId': 'cat-gifts',
              'name': 'Gifts',
              'amount': '169',
              'priorAmount': '129',
              'delta': '40',
              'color': 'plum',
            },
          ],
          'incomeSourceDeltas': <Map<String, dynamic>>[],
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

class _TrendsFakeClient implements SproutApiClient {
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
        'summary': {
          'transactionCount': 2,
          'income': '50',
          'expenses': '220',
          'surplus': '-170',
          'savingsRate': 0,
        },
        'spend': {
          'monthlyBars': <Map<String, dynamic>>[],
          'categoryShares': <Map<String, dynamic>>[],
          'topCategories': <Map<String, dynamic>>[],
          'topMerchants': <Map<String, dynamic>>[],
        },
        'surplus': <String, dynamic>{},
        'trends': {
          'granularity': 'monthly',
          'spent': [
            {'period': '2026-07', 'amount': '100'},
            {'period': '2026-08', 'amount': '120'},
          ],
          'saved': [
            {'period': '2026-07', 'amount': '20'},
            {'period': '2026-08', 'amount': '30'},
          ],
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

class _MerchantFakeClient implements SproutApiClient {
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
        'merchant': {'name': 'Whole Foods'},
        'totalSpent': '42',
        'transactionCount': 3,
        'monthlyTotals': [
          {'month': '2026-08', 'amount': '42'},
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

  @override
  Future<List<CategoryItem>> list() async => [];
}
