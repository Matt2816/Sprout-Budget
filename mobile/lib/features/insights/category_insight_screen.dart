import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_errors.dart';
import '../../core/api/insights_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/insights/insights_date_range_sheet.dart';
import '../../shared/widgets/insights/insights_range_filter_row.dart';
import '../../shared/widgets/insights/insight_detail_hero.dart';
import '../../shared/widgets/section_head.dart';
import '../../shared/widgets/sprout_palette_color.dart';
import '../../shared/widgets/tx_row.dart';
import '../categories/models/category_item.dart';
import '../transactions/models/transaction_item.dart';
import 'insights_state.dart';

/// Category spend drill-down — push from Insights rank rows.
class CategoryInsightScreen extends StatefulWidget {
  const CategoryInsightScreen({
    super.key,
    required this.category,
    required this.rangeState,
  });

  final CategoryItem category;
  final InsightsUiState rangeState;

  @override
  State<CategoryInsightScreen> createState() => _CategoryInsightScreenState();
}

class _CategoryInsightScreenState extends State<CategoryInsightScreen> {
  final _repository = InsightsRepository();

  late InsightsUiState _rangeState;
  var _loading = true;
  var _errorMessage = '';
  double _totalSpent = 0;
  double _shareOfSpending = 0;
  List<double> _monthlyTotals = const [];
  List<String> _monthlyLabels = const [];
  List<TransactionItem> _txs = const [];
  var _loadGeneration = 0;

  @override
  void initState() {
    super.initState();
    _rangeState = widget.rangeState;
    _load();
  }

  Future<void> _load() async {
    final generation = ++_loadGeneration;
    setState(() {
      _loading = true;
      _errorMessage = '';
    });
    try {
      final detail = await _repository.fetchCategoryInsight(
        widget.category.id,
        _rangeState,
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _totalSpent = detail.totalSpent;
        _shareOfSpending = detail.shareOfSpending;
        _monthlyTotals = detail.sparklineValues;
        _monthlyLabels = detail.sparklineMonths;
        _txs = detail.transactions;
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
        _errorMessage = 'Could not load category insights. Pull to refresh.';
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

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final sharePct = (_shareOfSpending * 100).round();
    final monthCount = _monthlyTotals.length;

    return Scaffold(
      backgroundColor: colors.paper,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
            children: [
              Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    icon: const Icon(Icons.chevron_left_rounded, size: 26),
                    onPressed: () => context.pop(),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      widget.category.name,
                      style: SproutFonts.body(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              InsightsRangeFilterRow(
                selectedIndex: _rangeState.segmentedRangeIndex,
                onSelected: (index) async {
                  setState(
                    () => _rangeState = _rangeState.withSegmentedRange(index),
                  );
                  await _load();
                },
                onDateTap: _openDateSheet,
              ),
              const SizedBox(height: 14),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_errorMessage.isNotEmpty)
                Text(
                  _errorMessage,
                  style: SproutFonts.body(fontSize: 13, color: colors.expense),
                )
              else ...[
                InsightDetailHero(
                  total: _totalSpent,
                  subtitle:
                      '$sharePct% of spending · ${_rangeState.formatDateRangeLabel()}',
                  chartSubtitle:
                      'Monthly spend · $monthCount months in selected range',
                  trendValues: _monthlyTotals,
                  trendLabels: _monthlyLabels,
                  legendLabel: widget.category.name,
                  trendColor: widget.category.paletteColor.resolve(colors),
                ),
                const SizedBox(height: 14),
                SectionHead(
                  title: 'Transactions',
                  marginTop: 4,
                  trailing: _txs.isNotEmpty
                      ? ReviewChip(label: '${_txs.length} in range')
                      : null,
                ),
                if (_txs.isEmpty)
                  Text(
                    'No transactions in this range.',
                    style: SproutFonts.body(fontSize: 13, color: colors.inkSoft),
                  )
                else
                  for (var i = 0; i < _txs.length; i++) ...[
                    if (i > 0)
                      Divider(height: 1, thickness: 1, color: colors.hair),
                    TxRow(
                      data: _txs[i].toTxRowData(
                        colors,
                        layout: TxRowLayout.categoryDetail,
                      ),
                    ),
                  ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
