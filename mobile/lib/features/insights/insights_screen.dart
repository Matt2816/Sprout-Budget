import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/api/api_errors.dart';
import '../../core/api/category_repository.dart';
import '../../core/api/insights_repository.dart';
import '../../core/routing/shell_tab_refresh_mixin.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/insights/insight_rank_row.dart';
import '../../shared/widgets/insights/insights_compare_card.dart';
import '../../shared/widgets/insights/insights_date_range_sheet.dart';
import '../../shared/widgets/insights/insights_hub_hero.dart';
import '../../shared/widgets/insights/insights_sticky_header.dart';
import '../../shared/widgets/section_head.dart';
import '../../shared/widgets/summary_pill.dart';
import '../categories/models/category_item.dart';
import 'data/insights_models.dart';
import 'insights_constants.dart';
import 'insights_state.dart';

/// Insights hub — Direction C spend/surplus compare.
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

  Future<void> _clearCustom() async {
    setState(() => _rangeState = _rangeState.clearCustomToMonth());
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

  void _openCategory(InsightRankEntry entry) {
    final category = _categoryForEntry(entry);
    if (category == null) return;
    context.push(
      '/insights/category/${category.id}',
      extra: (_rangeState, category),
    );
  }

  void _openMerchant(InsightRankEntry entry) {
    final key = entry.merchantKey ?? entry.label;
    context.push(
      '/insights/merchant/${Uri.encodeComponent(key)}',
      extra: _rangeState,
    );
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
            SliverPersistentHeader(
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
                      lens: index == 0
                          ? InsightsLens.spend
                          : InsightsLens.surplus,
                    );
                  });
                },
                onDateRangeTap: _openDateSheet,
                onClearCustom: _clearCustom,
                backgroundColor: colors.paper,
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
                        _rangeState.lens == InsightsLens.spend
                            ? 'No spending in this range. Try a different date range.'
                            : 'No activity in this range. Try a different date range.',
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

  List<Widget> _spendBody(SproutColors colors, InsightsSnapshot snapshot) {
    final compare = snapshot.compare;
    final showCompare = compare.available;
    final categoryRows = showCompare
        ? compare.categoryDeltas
        : snapshot.topCategories;

    return [
      InsightsHubHero(
        eyebrow: _heroEyebrow(compare),
        amount: snapshot.expenses,
        meta: _spendMeta(snapshot),
        amountColor: colors.expense,
      ),
      const SizedBox(height: 14),
      if (showCompare) ...[
        InsightsCompareCard(
          compare: compare,
          lens: InsightsLens.spend,
          preset: _rangeState.preset,
          onRowTap: _openCategory,
        ),
        const SizedBox(height: 14),
      ] else if (categoryRows.isNotEmpty) ...[
        const SectionHead(title: 'Top categories', marginTop: 0),
        InsightRankCard(
          children: [
            for (var i = 0; i < categoryRows.length; i++)
              InsightRankRow(
                entry: categoryRows[i],
                rank: i + 1,
                onTap: () => _openCategory(categoryRows[i]),
              ),
          ],
        ),
        const SizedBox(height: 14),
      ],
      if (snapshot.topMerchants.isNotEmpty) ...[
        SectionHead(
          title: 'Top merchants',
          marginTop: 0,
          trailing: Text(
            showCompare ? 'tap for txs' : 'in this range',
            style: SproutFonts.mono(fontSize: 9.5, color: colors.inkSoft),
          ),
        ),
        InsightRankCard(
          children: [
            for (var i = 0; i < snapshot.topMerchants.length; i++)
              InsightRankRow(
                entry: snapshot.topMerchants[i],
                rank: i + 1,
                onTap: () => _openMerchant(snapshot.topMerchants[i]),
              ),
          ],
        ),
        const SizedBox(height: 14),
      ],
      _footnote(
        colors,
        'One compare card · merchants separate · based on your ledger',
      ),
    ];
  }

  List<Widget> _surplusBody(SproutColors colors, InsightsSnapshot snapshot) {
    final compare = snapshot.compare;
    final showCompare = compare.available;
    final rate = snapshot.savingsRate;
    final rateLabel = rate != null
        ? '${rate.round()}% of income kept'
        : 'Income − spent · ${_rangeState.formatDateRangeLabel()}';
    final incomeRows = showCompare
        ? compare.incomeSourceDeltas
        : snapshot.topIncomeSources;

    return [
      InsightsHubHero(
        eyebrow: _heroEyebrow(compare, kept: true),
        amount: snapshot.surplus,
        meta: rateLabel,
        amountColor: colors.income,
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
      if (showCompare) ...[
        InsightsCompareCard(
          compare: compare,
          lens: InsightsLens.surplus,
          preset: _rangeState.preset,
          onRowTap: _openMerchant,
        ),
      ] else if (incomeRows.isNotEmpty) ...[
        const SectionHead(title: 'Income sources', marginTop: 0),
        InsightRankCard(
          children: [
            for (var i = 0; i < incomeRows.length; i++)
              InsightRankRow(
                entry: incomeRows[i],
                rank: i + 1,
                onTap: () => _openMerchant(incomeRows[i]),
              ),
          ],
        ),
      ] else ...[
        Text(
          'No income sources in this range.',
          style: SproutFonts.body(fontSize: 13, color: colors.inkSoft),
        ),
      ],
      const SizedBox(height: 14),
      _footnote(
        colors,
        'Same date range as Spend · no merchant list on Surplus',
      ),
    ];
  }

  String _heroEyebrow(InsightsCompare compare, {bool kept = false}) {
    if (_rangeState.preset == InsightsPreset.allTime) {
      return kept ? 'All time · kept' : 'All time';
    }
    if (_rangeState.preset == InsightsPreset.thisMonth) {
      final now = DateTime.now();
      final current = DateFormat('MMM yyyy').format(now);
      final prior = DateFormat('MMM').format(DateTime(now.year, now.month - 1));
      return kept ? '$current · vs $prior' : '$current · vs $prior';
    }
    if (compare.available && compare.prior != null) {
      return '${_rangeState.customRangePillLabel()} · vs prior';
    }
    return _rangeState.formatDateRangeLabel();
  }

  String _spendMeta(InsightsSnapshot snapshot) {
    final count = snapshot.transactionCount;
    if (_rangeState.preset == InsightsPreset.thisMonth) {
      return '$count transactions this month';
    }
    return '$count transactions in range';
  }

  Widget _footnote(SproutColors colors, String text) {
    return Text(
      text,
      textAlign: TextAlign.center,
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
    required this.onClearCustom,
    required this.backgroundColor,
  });

  final InsightsUiState rangeState;
  final ValueChanged<int> onRangeSegmentChanged;
  final ValueChanged<int> onLensChanged;
  final VoidCallback onDateRangeTap;
  final VoidCallback onClearCustom;
  final Color backgroundColor;

  @override
  double get minExtent => _extent;

  @override
  double get maxExtent => _extent;

  double get _extent {
    // title + chips + lens + paddings; + custom pill when active
    // Keep a small buffer — SliverPersistentHeader clips hard on overflow.
    var height = 140.0;
    if (rangeState.isCustomRange) height += 40;
    return height;
  }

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
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
            child: InsightsStickyHeader(
              rangeState: rangeState,
              onRangeSegmentChanged: onRangeSegmentChanged,
              onLensChanged: onLensChanged,
              onDateRangeTap: onDateRangeTap,
              onClearCustom: onClearCustom,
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
