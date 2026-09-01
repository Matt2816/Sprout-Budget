import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_errors.dart';
import '../../core/api/insights_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/insights/insight_detail_hero.dart';
import '../../shared/widgets/insights/insights_date_range_sheet.dart';
import '../../shared/widgets/insights/insights_range_filter_row.dart';
import '../../shared/widgets/section_head.dart';
import '../../shared/widgets/tx_row.dart';
import '../transactions/models/transaction_item.dart';
import 'insights_state.dart';

/// Merchant spend drill-down — push from Insights top merchants.
class MerchantInsightScreen extends StatefulWidget {
  const MerchantInsightScreen({
    super.key,
    required this.merchantName,
    required this.rangeState,
    InsightsRepository? repository,
  }) : _repository = repository;

  final String merchantName;
  final InsightsUiState rangeState;
  final InsightsRepository? _repository;

  @override
  State<MerchantInsightScreen> createState() => _MerchantInsightScreenState();
}

class _MerchantInsightScreenState extends State<MerchantInsightScreen> {
  late final InsightsRepository _repository =
      widget._repository ?? InsightsRepository();

  late InsightsUiState _rangeState;
  var _loading = true;
  var _errorMessage = '';
  double _totalSpent = 0;
  var _transactionCount = 0;
  List<double> _trendValues = const [];
  List<String> _trendLabels = const [];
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
      final detail = await _repository.fetchMerchantInsight(
        widget.merchantName,
        _rangeState,
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _totalSpent = detail.totalSpent;
        _transactionCount = detail.transactionCount;
        _trendValues = detail.trendValues;
        _trendLabels = detail.trendLabels;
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
        _errorMessage = 'Could not load merchant insights. Pull to refresh.';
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
                      widget.merchantName,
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
                      '$_transactionCount transactions · ${_rangeState.formatDateRangeLabel()}',
                  chartSubtitle: 'Monthly spend at this merchant',
                  trendValues: _trendValues,
                  trendLabels: _trendLabels,
                  legendLabel: widget.merchantName,
                  trendColor: colors.gold,
                ),
                const SizedBox(height: 14),
                SectionHead(
                  title: 'Transactions',
                  trailing: ReviewChip(label: '$_transactionCount in range'),
                  marginTop: 4,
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
                        layout: TxRowLayout.merchantDetail,
                      ),
                    ),
                  ],
                const SizedBox(height: 12),
                Text(
                  'Showing all ${widget.merchantName} transactions in the selected range.',
                  style: SproutFonts.body(
                    fontSize: 11,
                    color: colors.inkSoft,
                    height: 1.4,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
