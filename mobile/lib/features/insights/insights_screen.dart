import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_errors.dart';
import '../../core/api/category_repository.dart';
import '../../core/api/insights_repository.dart';
import '../../core/routing/shell_tab_refresh_mixin.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../core/utils/money_format.dart';
import '../../shared/widgets/chart_card.dart';
import '../../shared/widgets/insights/dual_trend_line_chart.dart';
import '../../shared/widgets/insights/insight_rank_row.dart';
import '../../shared/widgets/insights/insights_chart_data.dart';
import '../../shared/widgets/insights/insights_date_range_sheet.dart';
import '../../shared/widgets/insights/insights_lead_text.dart';
import '../../shared/widgets/insights/insights_sticky_header.dart';
import '../../shared/widgets/insights/surplus_hero_card.dart';
import '../../shared/widgets/insights/trend_chart_legend.dart';
import '../../shared/widgets/insights/trend_chart_stats.dart';
import '../../shared/widgets/insights/trend_line_chart.dart';
import '../../shared/widgets/section_head.dart';
import '../../shared/widgets/summary_pill.dart';
import '../categories/models/category_item.dart';
import 'data/insights_models.dart';
import 'insights_constants.dart';
import 'data/insights_placeholder_data.dart';
import 'insights_state.dart';

/// Insights hub — spending anatomy and savings rate.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen>
    with ShellTabRefreshMixin {
  final _repository = InsightsRepository();
  final _categories = CategoryRepository();

  var _loading = true;
  var _errorMessage = '';
  var _rangeState = const InsightsUiState();
  InsightsSnapshot? _snapshot;
  List<CategoryItem> _categoriesList = const [];
  var _loadGeneration = 0;

  @override
  int get shellTabIndex => 2;

  @override
  void onShellTabVisible() => _load(showLoading: false);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool showLoading = true}) async {
    final generation = ++_loadGeneration;
    setState(() {
      if (showLoading) _loading = true;
      _errorMessage = '';
    });
    try {
      final results = await Future.wait([
        _repository.fetchInsights(_rangeState),
        _categories.list(),
      ]);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _snapshot = results[0] as InsightsSnapshot;
        _categoriesList = results[1] as List<CategoryItem>;
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loading = false;
        _errorMessage = apiLoadErrorMessage(error);
      });
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _loading = false;
        _errorMessage = 'Could not load insights. Pull to refresh.';
      });
    }
  }

  Future<void> _openDateSheet() async {
    final updated = await InsightsDateRangeSheet.show(
      context,
      initialState: _rangeState,
    );
    if (updated == null || !mounted) return;
    setState(() => _rangeState = updated);
    await _load();
  }

  CategoryItem? _categoryForEntry(InsightRankEntry entry) {
    if (entry.categoryId == insightsUncategorizedHubCategoryId ||
        entry.categoryId == insightsUncategorizedCategoryId ||
        (entry.categoryId == null && entry.label == 'Uncategorized')) {
      return CategoryItem.uncategorized();
    }
    if (entry.categoryId != null) {
      for (final c in _categoriesList) {
        if (c.id == entry.categoryId) return c;
      }
    }
    if (entry.label == 'Uncategorized') {
      return CategoryItem.uncategorized();
    }
    for (final c in _categoriesList) {
      if (c.name == entry.label) return c;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final snapshot = _snapshot;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
              sliver: SliverPersistentHeader(
                pinned: true,
                delegate: _StickyHeaderDelegate(
                  rangeState: _rangeState,
                  onRangeSegmentChanged: (index) async {
                    setState(
                      () => _rangeState = _rangeState.withSegmentedRange(index),
                    );
                    await _load();
                  },
                  onLensChanged: (index) {
                    setState(() {
                      _rangeState = _rangeState.copyWith(
                        lens: index == 0 ? InsightsLens.spend : InsightsLens.surplus,
                      );
                    });
                  },
                  onDateRangeTap: _openDateSheet,
                  backgroundColor: colors.paper,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_errorMessage.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        _errorMessage,
                        style: SproutFonts.body(
                          fontSize: 13,
                          color: colors.expense,
                        ),
                      ),
                    )
                  else if (snapshot == null || !snapshot.hasData)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 24),
                      child: Text(
                        'No transactions in ${_rangeState.periodLabel()} yet. Capture or import activity to see insights here.',
                        style: SproutFonts.body(
                          fontSize: 13,
                          color: colors.inkSoft,
                          height: 1.45,
                        ),
                      ),
                    )
                  else ...[
                    if (_rangeState.lens == InsightsLens.surplus)
                      ..._surplusBody(colors, snapshot)
                    else
                      ..._spendBody(colors, snapshot),
                  ],
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _surplusBody(SproutColors colors, InsightsSnapshot snapshot) {
    final rate = snapshot.savingsRate;
    final rateLabel = rate != null ? '${rate.round()}%' : '—';
    final note = rate == null
        ? 'Add income in this period to calculate a savings rate.'
        : rate >= 0
            ? 'You kept $rateLabel of income ${_rangeState.periodLabel()}.'
            : 'Spending exceeded income ${_rangeState.periodLabel()}.';

    final weekly = _weeklyDualLineData(snapshot);
    final spentThisWeek = weekly.spent.isNotEmpty ? weekly.spent.last : 0.0;
    final savedThisWeek = weekly.saved.isNotEmpty ? weekly.saved.last : 0.0;
    final spentStats = computeTrendStats(weekly.spent);
    final savedStats = computeTrendStats(weekly.saved);

    return [
      if (snapshot.leadSurplus != null)
        InsightsLeadText(text: snapshot.leadSurplus!),
      SurplusHeroCard(
        surplus: snapshot.surplus,
        note: note,
        observation: snapshot.largestCategoryDelta,
      ),
      const SizedBox(height: 12),
      SummaryPillRow(
        pills: [
          SummaryPill(
            kind: SummaryPillKind.income,
            label: 'Income',
            amount: snapshot.income,
            compact: true,
          ),
          SummaryPill(
            kind: SummaryPillKind.expense,
            label: 'Spent',
            amount: -snapshot.expenses,
            compact: true,
          ),
        ],
      ),
      const SizedBox(height: 14),
      ChartCard(
        title: 'Spend vs saved',
        subtitle: '${_rangeState.formatDateRangeLabel()} · weekly trend',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DualTrendLineChart(
              spentValues: weekly.spent,
              savedValues: weekly.saved,
              xLabels: weekly.labels,
            ),
            TrendChartLegend(
              paddingTop: 12,
              items: [
                TrendChartLegendItem(
                  color: colors.expense,
                  label: 'Spent',
                  stat: spentThisWeek > 0
                      ? '${formatCurrency(spentThisWeek)} this wk'
                      : spentStats.average > 0
                          ? '${formatCurrency(spentStats.average)} avg'
                          : '—',
                ),
                TrendChartLegendItem(
                  color: colors.income,
                  label: 'Saved',
                  stat: savedThisWeek > 0
                      ? '${formatCurrency(savedThisWeek)} this wk'
                      : savedStats.average > 0
                          ? '${formatCurrency(savedStats.average)} avg'
                          : '—',
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      _footnote(
        colors,
        '${snapshot.transactionCount} transactions this month.',
      ),
    ];
  }

  List<Widget> _spendBody(SproutColors colors, InsightsSnapshot snapshot) {
    final dualLine = _monthlyDualLineData(snapshot);
    final spentStats = computeTrendStats(dualLine.spent);
    final savedStats = computeTrendStats(dualLine.saved);

    final spendLine = _spendingByMonthLine(snapshot);
    final spendLineStats = computeTrendStats(spendLine.values);
    final hasSpendLine = spendLine.values.any((v) => v > 0);

    return [
      if (snapshot.leadSpend != null) InsightsLeadText(text: snapshot.leadSpend!),
      ChartCard(
        title: 'Spend vs saved',
        subtitle: '${_rangeState.formatDateRangeLabel()} · monthly trend',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DualTrendLineChart(
              spentValues: dualLine.spent,
              savedValues: dualLine.saved,
              xLabels: dualLine.labels,
            ),
            TrendChartLegend(
              paddingTop: 12,
              items: [
                TrendChartLegendItem(
                  color: colors.expense,
                  label: 'Spent',
                  stat: spentStats.average > 0
                      ? '${formatCurrency(spentStats.average)} avg'
                      : '—',
                ),
                TrendChartLegendItem(
                  color: colors.income,
                  label: 'Saved',
                  stat: savedStats.average > 0
                      ? '${formatCurrency(savedStats.average)} avg'
                      : '—',
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 14),
      if (hasSpendLine) ...[
        ChartCard(
          title: 'Spending by month',
          subtitle: '${_rangeState.formatDateRangeLabel()} · monthly trend',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TrendChartStats(
                values: spendLine.values,
                labels: spendLine.labels,
              ),
              const SizedBox(height: 4),
              TrendLineChart(
                values: spendLine.values,
                xLabels: spendLine.labels,
                lineColor: colors.expense,
                dotMode: TrendDotMode.peakHighlighted,
                showYAxisLabels: true,
              ),
              TrendChartLegend(
                paddingTop: 10,
                items: [
                  TrendChartLegendItem(
                    color: colors.expense,
                    label: 'Total spend',
                    stat: spendLineStats.average > 0
                        ? '${formatCurrency(spendLineStats.average)} avg/mo'
                        : '—',
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
      ],
      if (snapshot.categorySlices.isNotEmpty) ...[
        ChartCard(
          title: 'Where it went',
          subtitle: 'Share of spending ${_rangeState.periodLabel()}',
          child: SpendingDonutChart(slices: snapshot.categorySlices),
        ),
        const SizedBox(height: 14),
      ],
      if (snapshot.topCategories.isNotEmpty) ...[
        SectionHead(title: 'Top categories', marginTop: 4),
        InsightRankCard(
          children: [
            for (var i = 0; i < snapshot.topCategories.length; i++)
              InsightRankRow(
                entry: snapshot.topCategories[i],
                rank: i + 1,
                onTap: () {
                  final category = _categoryForEntry(snapshot.topCategories[i]);
                  if (category == null) return;
                  context.push(
                    '/insights/category/${category.id}',
                    extra: (_rangeState, category),
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
      ],
      if (snapshot.topMerchants.isNotEmpty) ...[
        SectionHead(title: 'Top merchants', marginTop: 4),
        InsightRankCard(
          children: [
            for (var i = 0; i < snapshot.topMerchants.length; i++)
              InsightRankRow(
                entry: snapshot.topMerchants[i],
                rank: i + 1,
                onTap: () {
                  final entry = snapshot.topMerchants[i];
                  final key = entry.merchantKey ?? entry.label;
                  context.push(
                    '/insights/merchant/${Uri.encodeComponent(key)}',
                    extra: _rangeState,
                  );
                },
              ),
          ],
        ),
        const SizedBox(height: 14),
      ],
      _footnote(
        colors,
        'Based on your ledger. Open Activity to review or recategorize.',
      ),
      Center(
        child: TextButton(
          onPressed: () => context.go('/activity'),
          child: Text(
            'View all transactions',
            style: SproutFonts.body(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: colors.navy,
            ),
          ),
        ),
      ),
    ];
  }

  ({List<double> spent, List<double> saved, List<String> labels})
      _monthlyDualLineData(InsightsSnapshot snapshot) {
    if (snapshot.hasMonthlyTrends) {
      return (
        spent: snapshot.monthlyTrends.spentValues,
        saved: snapshot.monthlyTrends.savedValues,
        labels: _trendPointLabels(snapshot.monthlyTrends.spent),
      );
    }
    if (snapshot.hasWeeklyTrends &&
        _rangeState.preset == InsightsPreset.thisMonth) {
      return (
        spent: snapshot.weeklyTrends.spentValues,
        saved: snapshot.weeklyTrends.savedValues,
        labels: _trendPointLabels(snapshot.weeklyTrends.spent),
      );
    }
    final mock = InsightsPlaceholderData.monthlyDualTrend(_rangeState);
    return (spent: mock.spent, saved: mock.saved, labels: mock.labels);
  }

  ({List<double> spent, List<double> saved, List<String> labels})
      _weeklyDualLineData(InsightsSnapshot snapshot) {
    if (snapshot.hasWeeklyTrends) {
      return (
        spent: snapshot.weeklyTrends.spentValues,
        saved: snapshot.weeklyTrends.savedValues,
        labels: _trendPointLabels(snapshot.weeklyTrends.spent),
      );
    }
    final mock = InsightsPlaceholderData.weeklyDualTrend();
    return (spent: mock.spent, saved: mock.saved, labels: mock.labels);
  }

  ({List<double> values, List<String> labels}) _spendingByMonthLine(
    InsightsSnapshot snapshot,
  ) {
    if (snapshot.hasMonthlyTrends) {
      final spent = snapshot.monthlyTrends.spent;
      return (
        values: spent.map((p) => p.amount).toList(),
        labels: _trendPointLabels(spent),
      );
    }
    if (snapshot.monthlyBars.isEmpty) {
      return (values: const [], labels: const []);
    }
    return (
      values: snapshot.monthlyBars.map((m) => m.total).toList(),
      labels: snapshot.monthlyBars.map((m) => m.label).toList(),
    );
  }

  List<String> _trendPointLabels(List<TrendPoint> points) {
    return [
      for (final point in points)
        InsightsRepository.sparklineMonthLabel(point.period),
    ];
  }

  Widget _footnote(SproutColors colors, String text) {
    return Text(
      text,
      style: SproutFonts.body(
        fontSize: 11,
        color: colors.inkSoft,
        height: 1.4,
      ),
    );
  }
}

class _StickyHeaderDelegate extends SliverPersistentHeaderDelegate {
  _StickyHeaderDelegate({
    required this.rangeState,
    required this.onRangeSegmentChanged,
    required this.onLensChanged,
    required this.onDateRangeTap,
    required this.backgroundColor,
  });

  final InsightsUiState rangeState;
  final ValueChanged<int> onRangeSegmentChanged;
  final ValueChanged<int> onLensChanged;
  final VoidCallback onDateRangeTap;
  final Color backgroundColor;

  @override
  double get minExtent => 96;

  @override
  double get maxExtent => 96;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox(
      height: maxExtent,
      child: ClipRect(
        child: ColoredBox(
          color: backgroundColor,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: InsightsStickyHeader(
              rangeState: rangeState,
              onRangeSegmentChanged: onRangeSegmentChanged,
              onLensChanged: onLensChanged,
              onDateRangeTap: onDateRangeTap,
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _StickyHeaderDelegate oldDelegate) {
    return oldDelegate.rangeState != rangeState;
  }
}
