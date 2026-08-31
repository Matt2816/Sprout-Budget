import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../features/categories/models/category_item.dart';
import '../../features/insights/data/insights_engine.dart';
import '../../features/insights/data/insights_models.dart';
import '../../features/insights/insights_state.dart';
import '../../features/transactions/models/transaction_item.dart';
import '../../shared/widgets/chart_card.dart';
import '../../shared/widgets/sprout_palette_color.dart';
import '../theme/sprout_colors.dart';
import 'api_mappers.dart';
import 'category_repository.dart';
import 'sprout_api_client.dart';
import 'transaction_repository.dart';

/// Fetches insights from API with client-side engine fallback.
class InsightsRepository {
  InsightsRepository({
    SproutApiClient? client,
    TransactionRepository? transactions,
    CategoryRepository? categories,
  })  : _client = client ?? SproutApiClient.instance,
        _transactions = transactions ?? TransactionRepository(),
        _categories = categories ?? CategoryRepository();

  final SproutApiClient _client;
  final TransactionRepository _transactions;
  final CategoryRepository _categories;

  Future<InsightsSnapshot> fetchInsights(InsightsUiState rangeState) async {
    try {
      return await _fetchFromApi(rangeState);
    } on DioException catch (error) {
      if (_isOfflineError(error)) {
        return _fetchLocal(rangeState, isEstimate: true);
      }
      rethrow;
    }
  }

  Future<CategoryInsightSnapshot> fetchCategoryInsight(
    String categoryId,
    InsightsUiState rangeState,
  ) async {
    try {
      return await _fetchCategoryFromApi(categoryId, rangeState);
    } on DioException catch (error) {
      if (_isOfflineError(error)) {
        return _fetchCategoryLocal(categoryId, rangeState, isEstimate: true);
      }
      rethrow;
    }
  }

  Future<InsightsSnapshot> _fetchFromApi(InsightsUiState rangeState) async {
    final (start, endExclusive) = rangeState.resolveBounds();
    final params = <String, dynamic>{
      if (rangeState.preset.apiValue != null)
        'preset': rangeState.preset.apiValue
      else ...{
        'from': _isoDate(start),
        'to': _isoDate(endExclusive.subtract(const Duration(days: 1))),
      },
    };

    final response = await _client.get<Map<String, dynamic>>(
      '/api/v1/insights',
      queryParameters: params,
    );
    final data = response.data!;
    final categories = await _categories.list();
    return _mapInsightsResponse(data, categories);
  }

  Future<CategoryInsightSnapshot> _fetchCategoryFromApi(
    String categoryId,
    InsightsUiState rangeState,
  ) async {
    final (start, endExclusive) = rangeState.resolveBounds();
    final params = <String, dynamic>{
      if (rangeState.preset.apiValue != null)
        'preset': rangeState.preset.apiValue
      else ...{
        'from': _isoDate(start),
        'to': _isoDate(endExclusive.subtract(const Duration(days: 1))),
      },
    };

    final response = await _client.get<Map<String, dynamic>>(
      '/api/v1/insights/categories/$categoryId',
      queryParameters: params,
    );
    final data = response.data!;
    final categoryNames = await _categories.nameLookup();
    final items = ((data['transactions'] as Map<String, dynamic>?)?['items']
            as List<dynamic>? ??
        [])
        .cast<Map<String, dynamic>>()
        .map((json) => TransactionItem.fromJson(json, categoryNames: categoryNames))
        .toList();

    final monthlyRows = (data['monthlyTotals'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final monthlyTotals = monthlyRows
        .map((e) => double.tryParse(e['amount'] as String? ?? '') ?? 0)
        .toList();
    final sparklineMonths = monthlyRows
        .map((e) => _sparklineMonthLabel(e['month'] as String?))
        .toList();

    return CategoryInsightSnapshot(
      totalSpent: double.tryParse(data['totalSpent'] as String? ?? '') ?? 0,
      shareOfSpending: (data['shareOfSpending'] as num?)?.toDouble() ?? 0,
      sparklineValues: monthlyTotals,
      sparklineMonths: sparklineMonths,
      transactions: items,
    );
  }

  Future<InsightsSnapshot> _fetchLocal(
    InsightsUiState rangeState, {
    bool isEstimate = false,
  }) async {
    final results = await Future.wait([
      _transactions.list(limit: 500),
      _categories.list(),
    ]);
    final snapshot = InsightsEngine.compute(
      transactions: results[0] as List<TransactionItem>,
      categories: results[1] as List<CategoryItem>,
      rangeState: rangeState,
      colors: SproutColors.light,
    );
    return InsightsSnapshot(
      income: snapshot.income,
      expenses: snapshot.expenses,
      surplus: snapshot.surplus,
      savingsRate: snapshot.savingsRate,
      transactionCount: snapshot.transactionCount,
      categorySlices: snapshot.categorySlices,
      monthlyBars: snapshot.monthlyBars,
      topCategories: snapshot.topCategories,
      topMerchants: snapshot.topMerchants,
      leadSpend: snapshot.leadSpend,
      leadSurplus: snapshot.leadSurplus,
      largestCategoryDelta: snapshot.largestCategoryDelta,
      isEstimate: isEstimate,
    );
  }

  Future<CategoryInsightSnapshot> _fetchCategoryLocal(
    String categoryId,
    InsightsUiState rangeState, {
    bool isEstimate = false,
  }) async {
    final results = await Future.wait([
      _transactions.list(limit: 500),
      _categories.list(),
    ]);
    final txs = results[0] as List<TransactionItem>;
    final categories = results[1] as List<CategoryItem>;
    final overview = InsightsEngine.compute(
      transactions: txs,
      categories: categories,
      rangeState: rangeState,
      colors: SproutColors.light,
    );
    final detail = InsightsEngine.categoryDetail(
      categoryId: categoryId,
      transactions: txs,
      categories: categories,
      rangeState: rangeState,
      totalExpensesInRange: overview.expenses,
    );
    return CategoryInsightSnapshot(
      totalSpent: detail.totalSpent,
      shareOfSpending: detail.shareOfSpending,
      sparklineValues: detail.sparklineValues,
      sparklineMonths: detail.sparklineMonths,
      transactions: detail.transactions,
      isEstimate: isEstimate,
    );
  }

  static bool _isOfflineError(DioException error) {
    return error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout;
  }

  @visibleForTesting
  static bool isOfflineErrorForTest(DioException error) => _isOfflineError(error);

  InsightsSnapshot _mapInsightsResponse(
    Map<String, dynamic> data,
    List<CategoryItem> categories,
  ) {
    final colors = SproutColors.light;
    final summary = data['summary'] as Map<String, dynamic>? ?? {};
    final spend = data['spend'] as Map<String, dynamic>? ?? {};
    final surplus = data['surplus'] as Map<String, dynamic>? ?? {};

    final categoryById = {for (final c in categories) c.id: c};

    final monthlyBars = _mapMonthlyBars(spend['monthlyBars'] as List<dynamic>? ?? []);

    final categorySlices = (spend['categoryShares'] as List<dynamic>? ?? [])
        .map((slice) {
          final map = slice as Map<String, dynamic>;
          final categoryId = map['categoryId'] as String?;
          final category = categoryId != null ? categoryById[categoryId] : null;
          return DonutSlice(
            label: map['name'] as String? ?? 'Other',
            percent: (map['percent'] as num?)?.toDouble() ?? 0,
            color: category?.paletteColor.resolve(colors) ??
                paletteFromApiColor(map['color'] as String?).resolve(colors),
          );
        })
        .toList();

    final topCategories = _mapRankEntries(
      spend['topCategories'] as List<dynamic>? ?? [],
      categories,
      colors,
      includeCategoryId: true,
    );

    final topMerchants = _mapRankEntries(
      spend['topMerchants'] as List<dynamic>? ?? [],
      categories,
      colors,
      merchant: true,
    );

    return InsightsSnapshot(
      income: double.tryParse(summary['income'] as String? ?? '') ?? 0,
      expenses: double.tryParse(summary['expenses'] as String? ?? '')?.abs() ?? 0,
      surplus: double.tryParse(summary['surplus'] as String? ?? '') ?? 0,
      savingsRate: (summary['savingsRate'] as num?)?.toDouble(),
      transactionCount: summary['transactionCount'] as int? ?? 0,
      categorySlices: categorySlices,
      monthlyBars: monthlyBars,
      topCategories: topCategories,
      topMerchants: topMerchants,
      leadSpend: summary['leadSpend'] as String?,
      leadSurplus: summary['leadSurplus'] as String?,
      largestCategoryDelta: surplus['observation'] as String?,
    );
  }

  List<InsightRankEntry> _mapRankEntries(
    List<dynamic> rows,
    List<CategoryItem> categories,
    SproutColors colors, {
    bool includeCategoryId = false,
    bool merchant = false,
  }) {
    final categoryById = {for (final c in categories) c.id: c};
    return [
      for (final row in rows)
        () {
          final map = row as Map<String, dynamic>;
          final categoryId = map['categoryId'] as String?;
          final category = categoryId != null ? categoryById[categoryId] : null;
          return InsightRankEntry(
            label: merchant
                ? (map['merchant'] as String? ?? 'Unknown')
                : (map['name'] as String? ?? 'Other'),
            amount: double.tryParse(map['amount'] as String? ?? '') ?? 0,
            share: (map['share'] as num?)?.toDouble() ?? 0,
            categoryId: includeCategoryId ? categoryId : null,
            merchantKey: merchant ? map['merchant'] as String? : null,
            color: category?.paletteColor.resolve(colors),
          );
        }(),
    ];
  }

  List<StackedBarMonth> _mapMonthlyBars(List<dynamic> rows) {
    return [
      for (final row in rows)
        () {
          final map = row as Map<String, dynamic>;
          final segments = (map['segments'] as List<dynamic>? ?? [])
              .cast<Map<String, dynamic>>();
          double slot(int index) =>
              index < segments.length
                  ? double.tryParse(segments[index]['amount'] as String? ?? '') ??
                      0
                  : 0;
          final other = segments.length > 3
              ? segments.skip(3).fold<double>(
                    0,
                    (sum, seg) =>
                        sum +
                        (double.tryParse(seg['amount'] as String? ?? '') ?? 0),
                  )
              : 0.0;
          return StackedBarMonth(
            label: map['label'] as String? ?? '',
            housing: slot(0),
            transport: slot(1),
            food: slot(2),
            other: other,
          );
        }(),
    ];
  }

  static String _isoDate(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  static String _sparklineMonthLabel(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final parsed = DateTime.tryParse('$raw-01') ?? DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return DateFormat('MMM').format(parsed);
  }
}
