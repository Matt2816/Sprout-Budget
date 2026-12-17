import 'package:intl/intl.dart';

import '../../features/categories/models/category_item.dart';
import '../../features/insights/data/insights_models.dart';
import '../../features/insights/insights_state.dart';
import '../../features/transactions/models/transaction_item.dart';
import '../../shared/widgets/chart_card.dart';
import '../../shared/widgets/sprout_palette_color.dart';
import '../theme/sprout_colors.dart';
import '../utils/money_amount.dart';
import '../utils/sprout_dates.dart';
import 'api_mappers.dart';
import 'category_repository.dart';
import 'sprout_api_client.dart';

/// Fetches insights from the Sprout Finance API.
class InsightsRepository {
  InsightsRepository({
    SproutApiClient? client,
    CategoryRepository? categories,
  })  : _client = client ?? SproutApiClient.instance,
        _categories = categories ?? CategoryRepository();

  final SproutApiClient _client;
  final CategoryRepository _categories;

  Future<InsightsSnapshot> fetchInsights(InsightsUiState rangeState) async {
    return _fetchFromApi(rangeState);
  }

  Future<CategoryInsightSnapshot> fetchCategoryInsight(
    String categoryId,
    InsightsUiState rangeState,
  ) async {
    return _fetchCategoryFromApi(categoryId, rangeState);
  }

  Future<MerchantInsightSnapshot> fetchMerchantInsight(
    String merchantKey,
    InsightsUiState rangeState,
  ) async {
    return _fetchMerchantFromApi(merchantKey, rangeState);
  }

  Future<InsightsSnapshot> _fetchFromApi(InsightsUiState rangeState) async {
    final (start, endExclusive) = rangeState.resolveBounds();
    final params = <String, dynamic>{
      if (rangeState.preset.apiValue != null)
        'preset': rangeState.preset.apiValue
      else ...{
        'from': SproutDates.toIsoDate(start),
        'to': SproutDates.toIsoDate(
          endExclusive.subtract(const Duration(days: 1)),
        ),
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
        'from': SproutDates.toIsoDate(start),
        'to': SproutDates.toIsoDate(
          endExclusive.subtract(const Duration(days: 1)),
        ),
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
        .map((e) => parseMoneyAmount(e['amount']))
        .toList();
    final sparklineMonths = monthlyRows
        .map((e) => sparklineMonthLabel(e['month'] as String?))
        .toList();

    return CategoryInsightSnapshot(
      totalSpent: parseMoneyAmount(data['totalSpent']),
      shareOfSpending: (data['shareOfSpending'] as num?)?.toDouble() ?? 0,
      sparklineValues: monthlyTotals,
      sparklineMonths: sparklineMonths,
      transactions: items,
    );
  }

  Future<MerchantInsightSnapshot> _fetchMerchantFromApi(
    String merchantKey,
    InsightsUiState rangeState,
  ) async {
    final (start, endExclusive) = rangeState.resolveBounds();
    final params = <String, dynamic>{
      if (rangeState.preset.apiValue != null)
        'preset': rangeState.preset.apiValue
      else ...{
        'from': SproutDates.toIsoDate(start),
        'to': SproutDates.toIsoDate(
          endExclusive.subtract(const Duration(days: 1)),
        ),
      },
    };

    final encoded = Uri.encodeComponent(merchantKey);
    final response = await _client.get<Map<String, dynamic>>(
      '/api/v1/insights/merchants/$encoded',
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
    final trendValues = monthlyRows
        .map((e) => parseMoneyAmount(e['amount']))
        .toList();
    final trendLabels = monthlyRows
        .map((e) => sparklineMonthLabel(e['month'] as String?))
        .toList();

    return MerchantInsightSnapshot(
      merchantName:
          (data['merchant'] as Map?)?['name'] as String? ?? merchantKey,
      totalSpent: parseMoneyAmount(data['totalSpent']),
      transactionCount: data['transactionCount'] as int? ?? items.length,
      trendValues: trendValues,
      trendLabels: trendLabels,
      transactions: items,
    );
  }

  InsightsSnapshot _mapInsightsResponse(
    Map<String, dynamic> data,
    List<CategoryItem> categories,
  ) {
    final colors = SproutColors.light;
    final summary = data['summary'] as Map<String, dynamic>? ?? {};
    final spend = data['spend'] as Map<String, dynamic>? ?? {};
    final surplus = data['surplus'] as Map<String, dynamic>? ?? {};
    final trendsRaw = data['trends'] as Map<String, dynamic>? ?? {};
    final granularity = trendsRaw['granularity'] as String? ?? 'monthly';
    final trendSeries = _mapTrendSeriesFromApi(trendsRaw, granularity);
    final monthlyTrends = granularity == 'monthly' ? trendSeries : TrendSeries.empty;
    final weeklyTrends = granularity == 'weekly' ? trendSeries : TrendSeries.empty;

    final categoryById = {for (final c in categories) c.id: c};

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

    final topIncomeSources = _mapRankEntries(
      surplus['topIncomeSources'] as List<dynamic>? ?? [],
      categories,
      colors,
      merchant: true,
      incomeStyle: true,
    );

    final monthlyBars = _mapMonthlyBars(
      spend['monthlyBars'] as List<dynamic>? ?? [],
      colors,
      categoryById,
      topCategories: topCategories,
    );

    final monthlyTrendsMapped = monthlyTrends;
    final weeklyTrendsMapped = weeklyTrends;
    final compareRaw = data['compare'] as Map<String, dynamic>? ?? {};

    return InsightsSnapshot(
      income: parseMoneyAmount(summary['income']),
      expenses: parseMoneyAmount(summary['expenses']).abs(),
      surplus: parseMoneyAmount(summary['surplus']),
      savingsRate: (summary['savingsRate'] as num?)?.toDouble(),
      transactionCount: summary['transactionCount'] as int? ?? 0,
      categorySlices: categorySlices,
      monthlyBars: monthlyBars,
      topCategories: topCategories,
      topMerchants: topMerchants,
      topIncomeSources: topIncomeSources,
      leadSpend: summary['leadSpend'] as String?,
      leadSurplus: summary['leadSurplus'] as String?,
      largestCategoryDelta: surplus['observation'] as String?,
      monthlyTrends: monthlyTrendsMapped,
      weeklyTrends: weeklyTrendsMapped,
      compare: _mapCompare(compareRaw, categories, colors),
    );
  }

  InsightsCompare _mapCompare(
    Map<String, dynamic> raw,
    List<CategoryItem> categories,
    SproutColors colors,
  ) {
    final available = raw['available'] as bool? ?? false;
    if (!available) return InsightsCompare.unavailable;

    final categoryById = {for (final c in categories) c.id: c};
    final categoryDeltas = (raw['categoryDeltas'] as List<dynamic>? ?? []).map((row) {
      final map = row as Map<String, dynamic>;
      final categoryId = map['categoryId'] as String?;
      final category = categoryId != null ? categoryById[categoryId] : null;
      return InsightRankEntry(
        label: map['name'] as String? ?? 'Other',
        amount: parseMoneyAmount(map['amount']),
        share: 0,
        categoryId: categoryId,
        delta: parseMoneyAmount(map['delta']),
        color: category?.paletteColor.resolve(colors) ??
            paletteFromApiColor(map['color'] as String?).resolve(colors),
      );
    }).toList();

    final incomeSourceDeltas =
        (raw['incomeSourceDeltas'] as List<dynamic>? ?? []).map((row) {
      final map = row as Map<String, dynamic>;
      final merchant = map['merchant'] as String? ?? 'Unknown';
      return InsightRankEntry(
        label: merchant,
        amount: parseMoneyAmount(map['amount']),
        share: 0,
        merchantKey: merchant,
        delta: parseMoneyAmount(map['delta']),
        incomeStyle: true,
      );
    }).toList();

    return InsightsCompare(
      available: true,
      label: raw['label'] as String?,
      current: _mapCompareSide(raw['current'] as Map<String, dynamic>?),
      prior: _mapCompareSide(raw['prior'] as Map<String, dynamic>?),
      spendDelta: parseMoneyAmount(raw['spendDelta']),
      surplusDelta: parseMoneyAmount(raw['surplusDelta']),
      categoryDeltas: categoryDeltas,
      incomeSourceDeltas: incomeSourceDeltas,
    );
  }

  InsightsCompareSide? _mapCompareSide(Map<String, dynamic>? raw) {
    if (raw == null) return null;
    return InsightsCompareSide(
      from: raw['from'] as String? ?? '',
      to: raw['to'] as String? ?? '',
      label: raw['label'] as String? ?? '',
      income: parseMoneyAmount(raw['income']),
      expenses: parseMoneyAmount(raw['expenses']).abs(),
      surplus: parseMoneyAmount(raw['surplus']),
    );
  }

  TrendSeries _mapTrendSeriesFromApi(
    Map<String, dynamic> raw,
    String granularity,
  ) {
    final spent = _mapTrendPoints(raw['spent'] as List<dynamic>? ?? []);
    final saved = _mapTrendPoints(raw['saved'] as List<dynamic>? ?? []);
    if (spent.isEmpty && saved.isEmpty) return TrendSeries.empty;
    return TrendSeries(
      granularity: granularity,
      spent: spent,
      saved: saved,
    );
  }

  List<TrendPoint> _mapTrendPoints(List<dynamic> rows) {
    return [
      for (final row in rows)
        () {
          final map = row as Map<String, dynamic>;
          return TrendPoint(
            period: map['period'] as String? ?? '',
            amount: parseMoneyAmount(map['amount']),
          );
        }(),
    ];
  }

  List<InsightRankEntry> _mapRankEntries(
    List<dynamic> rows,
    List<CategoryItem> categories,
    SproutColors colors, {
    bool includeCategoryId = false,
    bool merchant = false,
    bool incomeStyle = false,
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
            amount: parseMoneyAmount(map['amount']),
            share: (map['share'] as num?)?.toDouble() ?? 0,
            categoryId: includeCategoryId ? categoryId : null,
            merchantKey: merchant ? map['merchant'] as String? : null,
            color: category?.paletteColor.resolve(colors),
            incomeStyle: incomeStyle,
          );
        }(),
    ];
  }

  List<StackedBarMonth> _mapMonthlyBars(
    List<dynamic> rows,
    SproutColors colors,
    Map<String, CategoryItem> categoryById, {
    required List<InsightRankEntry> topCategories,
  }) {
    final slotColors = [colors.navy, colors.slate, colors.gold];
    final orderedTops = topCategories
        .where((entry) => entry.categoryId != null && entry.categoryId!.isNotEmpty)
        .take(3)
        .toList();

    return [
      for (final row in rows)
        () {
          final map = row as Map<String, dynamic>;
          final rawSegments = (map['segments'] as List<dynamic>? ?? [])
              .cast<Map<String, dynamic>>();

          final amountById = <String, double>{};
          final labelById = <String, String>{};
          var otherAmount = 0.0;

          for (final segment in rawSegments) {
            final rawId = (segment['categoryId'] as String?)?.trim();
            final categoryId =
                rawId != null && rawId.isNotEmpty ? rawId : null;
            final amount = parseMoneyAmount(segment['amount']);
            if (categoryId == null) {
              otherAmount += amount;
              continue;
            }
            amountById[categoryId] = (amountById[categoryId] ?? 0) + amount;
            labelById[categoryId] =
                segment['name'] as String? ?? labelById[categoryId] ?? 'Other';
          }

          final segments = <BarSegment>[];
          if (orderedTops.isEmpty) {
            for (final entry in amountById.entries) {
              final category = categoryById[entry.key];
              segments.add(
                BarSegment(
                  categoryId: entry.key,
                  label: labelById[entry.key] ?? 'Other',
                  amount: entry.value,
                  color: category?.paletteColor.resolve(colors) ??
                      paletteFromApiColor(null).resolve(colors),
                ),
              );
            }
            if (otherAmount > 0) {
              segments.add(
                BarSegment(
                  label: 'Other',
                  amount: otherAmount,
                  color: colors.expense,
                ),
              );
            }
          } else {
            for (var i = 0; i < orderedTops.length; i++) {
              final top = orderedTops[i];
              final categoryId = top.categoryId!;
              final amount = amountById.remove(categoryId) ?? 0;
              if (amount <= 0) continue;
              final category = categoryById[categoryId];
              segments.add(
                BarSegment(
                  categoryId: categoryId,
                  label: top.label,
                  amount: amount,
                  color: top.color ??
                      category?.paletteColor.resolve(colors) ??
                      slotColors[i],
                ),
              );
            }
            final remainder = otherAmount +
                amountById.values.fold<double>(0, (sum, value) => sum + value);
            if (remainder > 0) {
              segments.add(
                BarSegment(
                  label: 'Other',
                  amount: remainder,
                  color: colors.expense,
                ),
              );
            }
          }

          return StackedBarMonth(
            label: map['label'] as String? ?? '',
            segments: segments,
          );
        }(),
    ];
  }

  static String sparklineMonthLabel(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    if (raw.contains('-W')) {
      return raw.replaceFirst('-W', ' W');
    }
    final parsed = SproutDates.parseApiDate('$raw-01') ??
        SproutDates.parseApiDate(raw);
    if (parsed == null) return raw;
    return DateFormat('MMM').format(parsed);
  }
}
