import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_errors.dart';
import '../../core/api/transaction_repository.dart';
import '../../core/routing/shell_tab_refresh_mixin.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../import/widgets/activity_add_sheet.dart';
import '../../shared/widgets/delete_confirm_dialog.dart';
import '../../shared/widgets/search_box.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/swipe_tx_row.dart';
import '../../shared/widgets/tx_row.dart';
import 'models/transaction_item.dart';

/// Transaction list backed by `/api/v1/transactions`.
class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({super.key});

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen>
    with ShellTabRefreshMixin {
  final _repository = TransactionRepository();
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  var _selectedFilter = 0;
  var _query = '';
  var _loading = true;
  var _loadingMore = false;
  var _errorMessage = '';
  List<TransactionItem> _items = const [];
  String? _nextCursor;
  var _loadGeneration = 0;

  static const _pageSize = 50;

  @override
  int get shellTabIndex => 1;

  @override
  void onShellTabVisible() => _load(showLoading: false);

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _load();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_loadingMore || _nextCursor == null || _loading) return;
    if (!_scrollController.hasClients) return;
    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      _loadMore();
    }
  }

  String? get _monthParam {
    if (_selectedFilter != 4) return null;
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  Future<void> _load({bool showLoading = true}) async {
    final generation = ++_loadGeneration;
    setState(() {
      if (showLoading) _loading = true;
      _errorMessage = '';
      _nextCursor = null;
    });
    try {
      final page = await _repository.listPage(
        limit: _pageSize,
        month: _monthParam,
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _items = page.items;
        _nextCursor = page.nextCursor;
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
        _errorMessage = 'Could not load transactions. Pull to refresh.';
      });
    }
  }

  Future<void> _loadMore() async {
    final cursor = _nextCursor;
    if (cursor == null || _loadingMore || _loading) return;
    final generation = _loadGeneration;
    setState(() => _loadingMore = true);
    try {
      final page = await _repository.listPage(
        limit: _pageSize,
        cursor: cursor,
        month: _monthParam,
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _items = [..._items, ...page.items];
        _nextCursor = page.nextCursor;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() => _loadingMore = false);
    }
  }

  List<TransactionGroup> get _filteredGroups {
    final query = _query.trim().toLowerCase();
    var items = _items.where((item) {
      return switch (_selectedFilter) {
        1 => item.amount > 0,
        2 => item.amount < 0,
        3 => item.needsReview,
        _ => true,
      };
    });

    if (query.isNotEmpty) {
      items = items.where((t) => t.name.toLowerCase().contains(query));
    }

    return groupTransactionsByDate(items.toList());
  }

  Future<void> _deleteTransaction(TransactionItem item) async {
    try {
      await _repository.delete(item.id);
      if (!mounted) return;
      setState(() => _items.removeWhere((tx) => tx.id == item.id));
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Transaction deleted',
          kind: SproutToastKind.info,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Could not delete transaction',
          kind: SproutToastKind.error,
        ),
      );
    }
  }

  void _openEdit(TransactionItem item) {
    context.push('/activity/transactions/${item.id}/edit', extra: item).then((result) {
      if (!mounted || result == null) return;
      if (result is String && result.startsWith('deleted:')) {
        final id = result.split(':').last;
        setState(() => _items.removeWhere((tx) => tx.id == id));
        return;
      }
      if (result is TransactionItem) {
        setState(() {
          final index = _items.indexWhere((tx) => tx.id == result.id);
          if (index >= 0) {
            _items[index] = result;
          }
        });
      }
    });
  }

  Future<void> _openAddChooser() async {
    final choice = await showActivityAddSheet(context);
    if (!mounted || choice == null) return;

    switch (choice) {
      case ActivityAddChoice.manual:
        final created = await context.push('/activity/transactions/new');
        if (created != null && mounted) {
          await _load();
        }
      case ActivityAddChoice.import:
        final imported = await context.push<bool>('/activity/import');
        if (imported == true && mounted) {
          await _load();
        }
    }
  }

  Future<void> _confirmHighStakesDelete(TransactionItem item) async {
    final confirmed = await showDeleteConfirmDialog(
      context,
      title: 'Delete this transaction?',
      body:
          '"${item.name}" will be removed from your ledger. '
          'This can\'t be undone.',
    );
    if (!context.mounted) return;
    if (confirmed) {
      await _deleteTransaction(item);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final groups = _filteredGroups;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Transactions',
                      style: SproutFonts.body(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                      ),
                    ),
                  ),
                  Material(
                    color: colors.navy,
                    borderRadius: BorderRadius.circular(10),
                    child: InkWell(
                      onTap: _openAddChooser,
                      borderRadius: BorderRadius.circular(10),
                      child: const SizedBox(
                        width: 34,
                        height: 34,
                        child: Icon(Icons.add, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SproutSearchBox(
              controller: _searchController,
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 10),
            FilterChipRow(
              labels: transactionFilterLabels,
              selectedIndex: _selectedFilter,
              onSelected: (index) {
                if (index == 3) {
                  context.push('/activity/review').then((_) {
                    if (mounted) _load();
                  });
                  return;
                }
                setState(() => _selectedFilter = index);
                if (index != 3) {
                  _load();
                }
              },
            ),
            const SizedBox(height: 10),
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
                  style: SproutFonts.body(fontSize: 13, color: colors.expense),
                ),
              )
            else if (groups.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'No transactions match your filters.',
                  style: SproutFonts.body(fontSize: 13, color: colors.inkSoft),
                ),
              )
            else
              for (final group in groups) ...[
                TxDateHeader(label: group.dateLabel),
                SwipeTxGroup(
                  children: [
                    for (final item in group.items)
                      SwipeTxRow(
                        data: item.toTxRowData(colors, showCategoryTag: true),
                        onEdit: () => _openEdit(item),
                        onDelete: () {
                          if (item.amount.abs() >= 500) {
                            _confirmHighStakesDelete(item);
                          } else {
                            _deleteTransaction(item);
                          }
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              if (_loadingMore)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_nextCursor != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Center(
                    child: TextButton(
                      onPressed: _loadMore,
                      child: Text(
                        'Load more',
                        style: SproutFonts.body(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: colors.navy,
                        ),
                      ),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
