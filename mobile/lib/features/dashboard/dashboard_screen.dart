import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_errors.dart';
import '../../core/api/transaction_repository.dart';
import '../../core/auth/auth_controller.dart';
import '../../core/routing/shell_tab_refresh_mixin.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../core/utils/money_format.dart';
import '../../shared/widgets/budget_bar.dart';
import '../../shared/widgets/section_head.dart';
import '../../shared/widgets/sprout_palette_color.dart';
import '../../shared/widgets/summary_pill.dart';
import '../../shared/widgets/tx_row.dart';
import '../categories/models/category_item.dart';
import '../../core/api/category_repository.dart';
import '../transactions/models/transaction_item.dart';
import '../transactions/models/transaction_review_page.dart';

/// Home dashboard backed by transaction and category APIs.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with ShellTabRefreshMixin {
  final _transactions = TransactionRepository();
  final _categories = CategoryRepository();

  var _loading = true;
  var _errorMessage = '';
  List<TransactionItem> _items = const [];
  List<CategoryItem> _categoriesList = const [];
  var _reviewCount = 0;
  var _loadGeneration = 0;

  @override
  int get shellTabIndex => 0;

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
      final now = DateTime.now();
      final results = await Future.wait([
        _transactions.listForMonth(now),
        _categories.summary(month: now),
        _transactions.listNeedsReview(limit: 1),
      ]);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _items = results[0] as List<TransactionItem>;
        _categoriesList = results[1] as List<CategoryItem>;
        _reviewCount = (results[2] as TransactionReviewPage).totalCount;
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
        _errorMessage = 'Could not load dashboard data. Pull to refresh.';
      });
    }
  }

  double get _netThisMonth =>
      _items.fold(0, (sum, item) => sum + item.amount);

  double get _incomeThisMonth => _items
      .where((item) => item.amount > 0)
      .fold(0, (sum, item) => sum + item.amount);

  double get _spentThisMonth => _items
      .where((item) => item.amount < 0)
      .fold(0.0, (sum, item) => sum + item.amount.abs());

  int get _reviewCountDisplay => _reviewCount;

  List<TransactionItem> get _recentTransactions {
    final sorted = List<TransactionItem>.of(_items)
      ..sort((a, b) {
        final aDate = a.transactionDate ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bDate = b.transactionDate ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });
    return sorted.take(5).toList();
  }

  List<BudgetBar> _budgetBars(SproutColors colors) {
    final ranked = List<CategoryItem>.of(_categoriesList)
      ..sort((a, b) => b.spent.compareTo(a.spent));

    return ranked
        .where((category) => category.budgetLimit > 0 || category.spent > 0)
        .take(4)
        .map(
          (category) => BudgetBar(
            name: category.name,
            spent: category.spent,
            limit: category.budgetLimit > 0 ? category.budgetLimit : 100,
            fillColor: category.paletteColor.resolve(colors),
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final topInset = MediaQuery.paddingOf(context).top;
    final auth = AuthController.instance;
    final userName = auth.displayName ?? 'there';

    return RefreshIndicator(
      onRefresh: _load,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              children: [
                Container(
                  width: double.infinity,
                  color: colors.navy,
                  padding: EdgeInsets.fromLTRB(18, topInset + 8, 18, 44),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hi, $userName',
                              style: SproutFonts.body(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Sprout Budget',
                              style: SproutFonts.body(
                                fontSize: 10,
                                color: Colors.white.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Icon(
                          Icons.settings_outlined,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Transform.translate(
                  offset: const Offset(0, -32),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colors.card,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: colors.shadowCard,
                      ),
                      child: _loading
                          ? const Padding(
                              padding: EdgeInsets.all(24),
                              child: Center(child: CircularProgressIndicator()),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'NET THIS MONTH',
                                  style: SproutFonts.mono(
                                    fontSize: 10,
                                    letterSpacing: 0.8,
                                    color: colors.inkSoft,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatCurrency(_netThisMonth),
                                  style: SproutFonts.display(
                                    fontSize: 32,
                                    color: colors.ink,
                                    letterSpacing: -0.32,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SummaryPillRow(
                                  pills: [
                                    SummaryPill(
                                      kind: SummaryPillKind.income,
                                      label: 'Income this month',
                                      amount: _incomeThisMonth,
                                      compact: true,
                                    ),
                                    SummaryPill(
                                      kind: SummaryPillKind.expense,
                                      label: 'Spent this month',
                                      amount: _spentThisMonth,
                                      compact: true,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                if (_errorMessage.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      _errorMessage,
                      style: SproutFonts.body(fontSize: 13, color: colors.expense),
                    ),
                  ),
                SectionHead(
                  title: 'Budgets',
                  trailingLabel: 'See all',
                  marginTop: 4,
                  onTrailingTap: () => context.push('/settings/categories'),
                ),
                for (final budget in _budgetBars(colors)) budget,
                SectionHead(
                  title: 'Recent transactions',
                  trailing: _reviewCountDisplay > 0
                      ? GestureDetector(
                          onTap: () => context.push('/activity/review').then((_) {
                            if (mounted) _load();
                          }),
                          child: ReviewChip(
                            label: '$_reviewCountDisplay need review',
                          ),
                        )
                      : null,
                ),
                if (_recentTransactions.isEmpty && !_loading)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No transactions this month.',
                      style: SproutFonts.body(fontSize: 13, color: colors.inkSoft),
                    ),
                  ),
                for (var i = 0; i < _recentTransactions.length; i++) ...[
                  if (i > 0)
                    Divider(height: 1, thickness: 1, color: colors.hair),
                  TxRow(
                    data: _recentTransactions.elementAt(i).toTxRowData(colors),
                  ),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
