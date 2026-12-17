import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:sprout_mobile/core/api/category_repository.dart';
import 'package:sprout_mobile/core/api/insights_repository.dart';
import 'package:sprout_mobile/core/api/sprout_api_client.dart';
import 'package:sprout_mobile/core/theme/sprout_theme.dart';
import 'package:sprout_mobile/features/categories/models/category_item.dart';
import 'package:sprout_mobile/features/insights/data/insights_models.dart';
import 'package:sprout_mobile/features/insights/insights_state.dart';
import 'package:sprout_mobile/features/insights/merchant_insight_screen.dart';

void main() {
  testWidgets('merchant route opens MerchantInsightScreen', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => context.push(
                  '/insights/merchant/${Uri.encodeComponent('Whole Foods')}',
                  extra: const InsightsUiState(),
                ),
                child: const Text('Open merchant'),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/insights/merchant/:merchantKey',
          builder: (context, state) {
            final merchantName = Uri.decodeComponent(
              state.pathParameters['merchantKey']!,
            );
            final rangeState = state.extra is InsightsUiState
                ? state.extra! as InsightsUiState
                : const InsightsUiState();
            return MerchantInsightScreen(
              merchantName: merchantName,
              rangeState: rangeState,
              repository: _FakeMerchantInsightsRepository(),
            );
          },
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(
        theme: SproutTheme.light(),
        routerConfig: router,
      ),
    );

    await tester.tap(find.text('Open merchant'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Whole Foods'), findsWidgets);
    expect(find.text('Transactions'), findsOneWidget);
    expect(find.textContaining('14 transactions in this range'), findsOneWidget);
  });
}

class _FakeMerchantInsightsRepository extends InsightsRepository {
  _FakeMerchantInsightsRepository()
      : super(
          client: _ThrowingClient(),
          categories: _ThrowingCategoryRepository(),
        );

  @override
  Future<MerchantInsightSnapshot> fetchMerchantInsight(
    String merchantKey,
    InsightsUiState rangeState,
  ) async {
    return MerchantInsightSnapshot(
      merchantName: merchantKey,
      totalSpent: 842,
      transactionCount: 14,
      trendValues: const [58, 62, 47, 91],
      trendLabels: const ['Apr', 'May', 'Jun', 'Jul'],
      transactions: const [],
    );
  }
}

class _ThrowingClient implements SproutApiClient {
  @override
  Dio get dio => throw UnimplementedError();

  @override
  void refreshBaseUrl() {}

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) {
    throw UnimplementedError();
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

class _ThrowingCategoryRepository extends CategoryRepository {
  @override
  Future<Map<String, String>> nameLookup() async => {};

  @override
  Future<List<CategoryItem>> list() async => [];
}
