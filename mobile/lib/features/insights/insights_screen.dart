import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_errors.dart';
import '../../core/api/category_repository.dart';
import '../../core/api/insights_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/chart_card.dart';
import '../../shared/widgets/insights/insight_rank_row.dart';
import '../../shared/widgets/insights/insights_date_range_sheet.dart';
import '../../shared/widgets/insights/insights_lead_text.dart';
import '../../shared/widgets/insights/insights_sticky_header.dart';
import '../../shared/widgets/insights/surplus_hero_card.dart';
import '../../shared/widgets/section_head.dart';
import '../../shared/widgets/summary_pill.dart';
import '../categories/models/category_item.dart';
import 'data/insights_models.dart';
import 'insights_state.dart';

/// Insights hub — spending anatomy and savings rate.
class InsightsScreen extends StatefulWidget {
  const InsightsScreen({super.key});

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  final _repository = InsightsRepository();
  final _categories = CategoryRepository();

  var _loading = true;
  var _errorMessage = '';
  var _rangeState = const InsightsUiState();
  InsightsSnapshot? _snapshot;
  List<CategoryItem> _categoriesList = const [];
  var _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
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
    if (entry.categoryId == null && entry.label == 'Uncategorized') {
      return CategoryItem.uncategorized();
    }
    if (entry.categoryId != null) {
      for (final c in _categoriesList) {
        if (c.id == entry.categoryId) return c;
      }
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

    return [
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
      _footnote(
        colors,
        '${snapshot.transactionCount} transactions in ${_rangeState.periodLabel()}. '
        'Transfer-aware surplus arrives in a later update.',
      ),
    ];
  }

  List<Widget> _spendBody(SproutColors colors, InsightsSnapshot snapshot) {
    final barLegend = _barLegendLabels(snapshot, colors);

    return [
      if (snapshot.leadSpend != null) InsightsLeadText(text: snapshot.leadSpend!),
      if (snapshot.monthlyBars.any((m) => m.total > 0)) ...[
        ChartCard(
          title: 'Spending by month',
          subtitle: 'Last 6 months · top categories stacked',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SpendingBarChart(months: snapshot.monthlyBars),
              const SizedBox(height: 16),
              Wrap(
                spacing: 14,
                runSpacing: 8,
                children: [
                  for (final item in barLegend)
                    ChartLegendItem(color: item.$1, label: item.$2),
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
                onTap: () => context.go('/activity'),
              ),
          ],
        ),
        const SizedBox(height: 14),
      ],
      _footnote(
        colors,
        'Based on ${snapshot.transactionCount} transactions. '
        'Open Activity to review or recategorize.',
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

  List<(Color, String)> _barLegendLabels(
    InsightsSnapshot snapshot,
    SproutColors colors,
  ) {
    final slotColors = [colors.navy, colors.slate, colors.gold];
    final top = snapshot.topCategories
        .where((entry) => entry.categoryId != null && entry.categoryId!.isNotEmpty)
        .take(3)
        .toList();

    Color? colorForCategory(String categoryId) {
      for (final month in snapshot.monthlyBars) {
        for (final segment in month.segments) {
          if (segment.categoryId == categoryId && segment.color != null) {
            return segment.color;
          }
        }
      }
      return null;
    }

    if (top.isNotEmpty) {
      return [
        for (var i = 0; i < top.length; i++)
          (
            colorForCategory(top[i].categoryId!) ??
                top[i].color ??
                slotColors[i],
            top[i].label,
          ),
        (colors.expense, 'Other'),
      ];
    }

    final seen = <String>{};
    final items = <(Color, String)>[];
    for (final month in snapshot.monthlyBars) {
      for (final segment in month.segments) {
        final key = segment.categoryId ?? segment.label;
        if (!seen.add(key)) continue;
        items.add((segment.color ?? colors.navy, segment.label));
        if (items.length >= 4) break;
      }
      if (items.length >= 4) break;
    }
    return items;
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
  double get minExtent => 132;

  @override
  double get maxExtent => 132;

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
